extends QASuite
## Repeated missions, restarts and map changes while memory, nodes, orphans and objects are counted.
## --cycles=12 --maps=training --play=6 (game seconds per cycle)
func run() -> void:
	var maps := Array(QA.arg("maps", "training").split(",", false)); var cycles := int(QA.number("cycles", 12)); var rows: Array[Dictionary] = []
	QA.watch.take_errors(); var problem := ""; var modes := Array(QA.arg("modes", "clearance,recovery,survival").split(",", false))
	for i in cycles:
		var cfg := make_config(maps[i % maps.size()], modes[i % modes.size()], QA.arg("difficulty", "regular"), i + 1)
		problem = await load_mission(cfg)
		if problem != "": break
		var bot := QABot.new(StringName(QA.arg("bot", "win"))); Game.player.set(&"controller", bot); await _play_for(QA.number("play", 6.0)); bot.release()
		if i % 2 == 0:                                   # every other cycle ends through a restart
			Game.restart_mission()
			if not await wait_until(func() -> bool: return Game.state == Game.State.PLAYING, load_limit): problem = "restart did not reach play"; break
			await _play_for(1.0)
		await Game.to_menu(); await frames(12)
		var m := memory(); m.pooled = _pooled(); m.live_nodes = m.nodes - m.pooled; m.cycle = i; m.map = maps[i % maps.size()]; rows.append(m); print("SOAK ", JSON.stringify(m)); _counts.append(_census())
	var out := {maps = maps, cycles = rows.size(), errors = QA.watch.take_errors(), status = "fail", reason = problem}
	if problem == "": out.merge(_judge_growth(rows, maps.size()), true)
	if out.reason == "" and not out.errors.is_empty(): out.reason = "%d errors in the log" % out.errors.size()
	if out.reason == "": out.status = "pass"
	report(out)

func _play_for(s: float) -> void:
	var until: float = Game.mission.elapsed + s
	await wait_until(func() -> bool: return Game.state != Game.State.PLAYING or Game.mission.elapsed >= until, 60.0)

## Compares the same map at the start and at the end, after the first rounds have filled caches and pools.
func _judge_growth(rows: Array[Dictionary], period: int) -> Dictionary:
	var warm := maxi(period * 3, rows.size() / 3)
	if rows.size() < warm + 4: return {reason = "too few cycles to judge growth"}
	var a := rows.slice(warm, warm + 2); var b := rows.slice(-2); var n := float(rows.size() - 1 - warm); var g := {}
	for k: String in ["static_mb", "nodes", "live_nodes", "pooled", "orphans", "objects", "resources", "video_mb"]: g[k] = snappedf(((b[0][k] + b[1][k]) - (a[0][k] + a[1][k])) * 0.5 / n, 0.001)
	# a cycle in which a pool grew says nothing about lost objects, so only the others are averaged
	var steady: Array[float] = []
	for i in range(warm + 1, rows.size()):
		if rows[i].pooled == rows[i - 1].pooled: steady.append(rows[i].objects - rows[i - 1].objects)
	if not steady.is_empty(): g.objects = snappedf(steady.reduce(func(x: float, y: float) -> float: return x + y, 0.0) / steady.size(), 0.1)
	var why := ""
	if b[1].orphans > 0: why = "%d orphan nodes at the end" % b[1].orphans
	elif g.live_nodes > 0.5: why = "%.1f nodes leak per cycle" % g.live_nodes
	elif b[1].pooled > MAX_POOLED: why = "the pools have grown to %d nodes" % b[1].pooled
	elif g.objects > 25.0: why = "%.0f objects leak per cycle" % g.objects
	elif g.static_mb > 0.6: why = "%.2f MB leak per cycle" % g.static_mb
	return {growth_per_cycle = g, first = rows[0], last = rows[-1], grew = _grown(warm), reason = why}

## Nodes kept for reuse (ragdolls, effects). They grow until the busiest moment so far is covered, which is
## no leak as long as they stay below a sane total.
const MAX_POOLED := 3000
func _pooled() -> int:
	var n := 0
	for c in get_tree().root.get_children():
		if String(c.name).ends_with("Pool"): n += c.find_children("*", "", true, false).size() + 1
	return n

## Nodes in the menu by their place in the tree, so a leak has an address.
var _counts: Array[Dictionary] = []
func _census() -> Dictionary:
	var out := {}
	for n in get_tree().root.find_children("*", "", true, false):
		var p := String(n.get_path()).split("/"); var k := "/".join(p.slice(2, 5)); k = RegEx.create_from_string("[@0-9]+").sub(k, "#", true)
		out[k] = out.get(k, 0) + 1
	return out
func _grown(warm: int) -> Dictionary:
	var out := {}
	for k: String in _counts[-1]:
		var d: int = _counts[-1][k] - int(_counts[warm].get(k, 0))
		if d > 1: out[k] = d
	return out
