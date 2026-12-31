extends Node
## How opponents are spread over the buildings: parties, rooms and distances for twenty seeds of each map.
func run() -> void:
	for id: StringName in [&"residence", &"ward17", &"level38"]:
		var m: MapRoot = (load("res://maps/%s/%s.scn" % [id, id]) as PackedScene).instantiate(); add_child(m); Game.map = m
		for i in 30: await get_tree().physics_frame
		var p := MissionPopulation.new(m); var info: MapInfo = Game.maps[id]
		for level: StringName in [&"regular", &"veteran"]:
			var d: DifficultyData = Game.difficulties[level]; var rooms := 0.0; var near := 0.0; var people := 0.0; var alone := 0.0; var first := 0.0; var most := 0; var far := 0.0; var open := 0.0; var most_open := 0; var floors := 0.0
			for s in 20:
				var rng := RandomNumberGenerator.new(); rng.seed = s * 77 + 5; var n := MissionPopulation.head_count(info, d, rng); var start := p.choose_start(n, rng); var got := p.choose_spawns(n, start.global_position, rng); var seen := {}
				people += got.size(); var closest := INF; var o := got.filter(func(a: EnemySpawn) -> bool: return p._open.has(a)).size(); open += o; most_open = maxi(most_open, o); var ys := {}; for a in got: ys[roundi(a.global_position.y / 2.0)] = true
				floors += ys.size()
				for a in got:
					seen[a.room_id] = true; var c := 0
					for b in got: c += int(a != b and a.global_position.distance_to(b.global_position) < 9.0)
					near += c; most = maxi(most, c + 1); alone += int(c == 0); var w := p.walk(start.global_position, a.global_position); closest = minf(closest, w); far = maxf(far, w)
				rooms += seen.size(); first += closest
			print("SPREAD %-10s %-8s %4.1f people in %4.1f rooms, %.1f others within 9 m, never more than %d together, %2.0f %% alone, first one after %.0f m, last one up to %.0f m, in sight from around the start %.1f (at most %d), storeys %.1f" % [id, level, people / 20, rooms / 20, near / people, most, 100.0 * alone / people, first / 20, far, open / 20, most_open, floors / 20])
		m.queue_free(); await get_tree().process_frame
