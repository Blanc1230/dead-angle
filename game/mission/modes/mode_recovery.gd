class_name ModeRecovery
extends MissionMode
## Find the thing the briefing named, then leave through any exit. Taking it is heard nearby, and sooner or later somebody
## finds it gone, so the way out is contested.
const STANDARD_ITEM := "res://interact/mission_item.tscn"      ## document_case, data_drive
const FURTHER_ITEMS := preload("res://mission/recovery_item.gd")
const MIN_ITEM_WALK := 12.0
var item: Node3D                    ## MissionItem
var spot: Marker3D
var taken := false
var _hinted := false
var _exit: Marker3D
var _supplies: MissionSupplies
var _recheck := 0.0
var _reports: Array[Dictionary] = []     ## {time, enemy, position, confidence, from}: news travels, it does not teleport
const LOOKS_AFTER := Vector2(20.0, 45.0) ## seconds until somebody comes to see that the thing is still there
var _check := 0.0
var _told := false                       ## somebody has seen that it is gone

func prepare() -> void:
	spot = _choose_spot(director.stream("item"))
	if spot == null: push_error("No objective point can be reached; the mission is called off"); return
	item = _make_item(director.briefing.item); add_child(item); item.global_transform = spot.global_transform
	item.connect(&"taken", _on_taken)
	var people := director.populate(director.head_count(), spot.global_position); director.briefing.estimate_around(people, director.stream("estimate"))
	_supplies = MissionSupplies.new(director); _supplies.scatter([spot]); _supplies.carried(people, AIDirector.SMALL_GROUP)
	_exit = director.nearest_exit()

func _make_item(kind: String) -> Node3D:
	if FURTHER_ITEMS.PROMPTS.has(kind): var own := FURTHER_ITEMS.new(); own.name = "MissionItem"; own.what = kind; return own
	var n: Node3D = (load(STANDARD_ITEM) as PackedScene).instantiate(); n.set(&"kind", kind); return n

func begin() -> void:
	if spot == null: director.end(&"aborted")

## Far enough to need a search: one of the more distant half of all points.
func _choose_spot(rng: RandomNumberGenerator) -> Marker3D:
	var from := director.start.global_position; var far := []; var all := []
	for m in director.map.objective_points:
		var d := director.population.walk(from, m.global_position)
		if d == INF: push_error("Objective point %s cannot be reached" % m.name); continue
		if director.population.reach_from(m.global_position).size() < 2: push_warning("Objective point %s of %s is out of reach for a hand" % [m.name, director.info.id]); continue
		all.append([d, m])
	if all.is_empty(): return null
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for i in all.size():
		if i < ceili(all.size() * 0.6) and (all[i][0] >= MIN_ITEM_WALK or far.is_empty()): far.append(all[i][1])
	return far[rng.randi() % far.size()] if not far.is_empty() else all[0][1]

## Rooms with a possible hiding place that are certainly empty, for the briefing.
func empty_rooms(count: int) -> Array[RoomVolume]:
	var out: Array[RoomVolume] = []; var here := director.map.room_at(spot.global_position + Vector3.UP * 0.5) if spot else null
	for m: Marker3D in MissionPopulation.shuffled(director.map.objective_points, director.stream("searched")):
		var r := director.map.room_at(m.global_position + Vector3.UP * 0.5)
		if out.size() < count and r and r != here and not r in out: out.append(r)
	return out

func _on_taken(_by: Node) -> void:
	if taken: return
	taken = true; _exit = director.nearest_exit(); director.refresh_objective()
	Events.noise.emit(spot.global_position, 12.0, &"object", director.player); _check = director.stream("reaction").randf_range(LOOKS_AFTER.x, LOOKS_AFTER.y)

## Who was near enough has heard it. Nobody else can know. But a thing like that is looked after: the nearest one comes by, and whoever finds
## the place empty calls the others. What they learn is where it was, not where the player is.
func _look_after(delta: float) -> void:
	var at := spot.global_position; _check -= delta
	if _check <= 0.0:
		_check = LOOKS_AFTER.y; var near: Enemy = null; var least := INF
		for e in director.living():
			var d := director.population.walk(e.global_position, at) if e.brain.calm() else INF
			if d < least: least = d; near = e
		if near: near.check_on(at)
	for e in director.living():
		var gap := e.global_position.distance_squared_to(at)
		if gap < 9.0 and absf(e.global_position.y - at.y) < 1.7 and (gap < 2.5 or e.world.clear(e.eye_position(), at + Vector3.UP * 0.15)): _spread(e); return

func _spread(who: Enemy) -> void:
	_told = true; AIDirector.current.squad.say(who, &"gone", true)
	var rng := director.stream("news"); var d := director.difficulty; var order := MissionPopulation.shuffled(director.living().filter(func(e: Enemy) -> bool: return e != who), rng)
	var searching := ceili(order.size() * lerpf(0.35, 0.75, d.communication)); var guards := mini(1 + int(d.decision_quality > 0.6), order.size() - searching)
	for i in order.size():
		if i < searching: _reports.append({time = rng.randf_range(1.5, 6.0) + i * 0.8, enemy = order[i], position = spot.global_position, confidence = 0.65, from = who})
		elif i < searching + guards: _reports.append({time = rng.randf_range(4.0, 10.0), enemy = order[i], position = director.nearest_exit_to(spot.global_position).global_position, confidence = 0.45, from = who})
	who.receive_report(spot.global_position, 0.65, null)

func tick(delta: float) -> void:
	for i in range(_reports.size() - 1, -1, -1):
		_reports[i].time -= delta
		if _reports[i].time > 0.0: continue
		var r: Dictionary = _reports.pop_at(i)
		if is_instance_valid(r.enemy) and r.enemy.alive: r.enemy.receive_report(r.position, r.confidence, r.from if is_instance_valid(r.from) else null)
	if not taken: _maybe_hint(); return
	if not _told: _look_after(delta)
	_recheck -= delta
	if _recheck <= 0.0:
		_recheck = 1.0; var e := director.nearest_exit()
		if e != _exit: _exit = e; director.refresh_objective()
	if director.has_left(delta): director.end(&"complete")

## Forgiving levels name the room after a long search, never the exact place.
func _maybe_hint() -> void:
	if _hinted or director.difficulty.recovery < 0.4: return
	if director.elapsed < lerpf(300.0, 150.0, clampf((director.difficulty.recovery - 0.4) / 0.35, 0.0, 1.0)): return
	_hinted = true; director.refresh_objective()

func _hint_position() -> Variant:
	if not _hinted: return null
	var room := director.map.room_at(spot.global_position + Vector3.UP * 0.5)
	return director.population.on_mesh(room.global_position - Vector3.UP * room.size.y * 0.45) if room else director.point_near(spot.global_position, 5.0, director.stream("hint"))

func nearest_exit() -> Marker3D: return director.nearest_exit()
func progress() -> Vector2i: return Vector2i(int(taken) + int(director.outcome() == &"complete"), 2)
func objective() -> Dictionary:
	if taken: return {key = &"OBJ_EXTRACT", done = 1, total = 2, position = _exit.global_position}
	return {key = &"OBJ_FIND_HINT" if _hinted else StringName("OBJ_FIND_" + director.briefing.item.to_upper()), done = 0, total = 2, position = _hint_position()}
func details() -> Dictionary: return {item_taken = taken, item = director.briefing.item}
