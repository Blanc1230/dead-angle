extends Node
## How long a map needs before paths work when another map was just removed, and whether blocking helps.
func run() -> void:
	var packed: PackedScene = load("res://maps/training/training.scn")
	for variant: String in ["wait", "wait", "block 0", "block 0", "block 4", "wait", "wait slow frames"]:
		var m: MapRoot = packed.instantiate(); add_child(m); var nav := m.get_world_3d().navigation_map; var it := NavigationServer3D.map_get_iteration_id(nav); var t := Time.get_ticks_usec(); var n := 0
		if variant.begins_with("block"):
			for i in variant.get_slice(" ", 1).to_int(): await get_tree().physics_frame
			while not _ready_now(m) and n < 500: NavigationServer3D.map_force_update(nav); OS.delay_msec(1); n += 1
		else:
			while not _ready_now(m) and n < 2000:
				await get_tree().physics_frame; n += 1
				if variant.ends_with("slow frames"): OS.delay_msec(8)
		print("NAVSYNC ", variant, ": iteration ", it, " -> ", NavigationServer3D.map_get_iteration_id(nav), " ready ", _ready_now(m), " after ", n, " rounds, ", (Time.get_ticks_usec() - t) / 1000.0, " ms")
		m.queue_free(); await get_tree().process_frame; await get_tree().process_frame
func _ready_now(m: MapRoot) -> bool:
	var a := m.player_starts[0].global_position; var nav := m.get_world_3d().navigation_map
	return NavigationServer3D.map_get_closest_point_owner(nav, a) == m.nav_region.get_rid() and NavigationServer3D.map_get_path(nav, a, m.enemy_spawns[5].global_position, true).size() > 1
