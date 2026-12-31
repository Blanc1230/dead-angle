extends "res://qa/tools/player_common.gd"
## Which spawns can be reached on foot from the first start? Separates navigation gaps from movement faults.
func run() -> void:
	var m := await load_map(QA.args.get("map", "residence")); await ticks(60); var nav := m.get_world_3d().navigation_map; var good := 0; var lost := {}
	for s in m.enemy_spawns:
		var path := NavigationServer3D.map_get_path(nav, m.player_starts[0].global_position, s.global_position, true)
		if path.size() and path[-1].distance_to(s.global_position) < 0.6: good += 1
		else: lost[s.room_id] = true
	print("INFO %d of %d spawns reachable from %s, unreachable rooms %s" % [good, m.enemy_spawns.size(), m.player_starts[0].name, lost.keys()])
