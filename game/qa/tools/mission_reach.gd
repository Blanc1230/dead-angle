extends Node
## Can every objective point be used? Puts each kind of item there and tries to focus it from every standing place
## around, with the player's own reach. tools/gd tool res://qa/tools/mission_reach.gd [--maps=ward17]
func run() -> void:
	var bad := 0
	for id: String in QA.arg("maps", "training,residence,ward17,level38").split(","):
		var info: MapInfo = Game.maps[StringName(id)]
		if not ResourceLoader.exists(info.scene_path): continue
		var map: MapRoot = (load(info.scene_path) as PackedScene).instantiate(); add_child(map); Game.map = map
		for i in 400:
			await get_tree().physics_frame
			if MissionDirector.navigation_ready(map): break
		var pop := MissionPopulation.new(map); var space := map.get_world_3d().direct_space_state; var list := PackedStringArray()
		for m in map.objective_points:
			var hands := pop.reach_from(m.global_position); var room := map.room_at(m.global_position + Vector3.UP * 0.5); var worst := 99
			for kind: String in ["document_case", "data_drive", "sample_box", "ledger", "key_module"]:
				var item := _make(kind); map.add_child(item); item.global_transform = m.global_transform; await get_tree().physics_frame; await get_tree().physics_frame; var ok := 0
				for p in hands:
					for h: float in [1.66, 1.1]:
						var eye := p + Vector3.UP * h; var at := item.global_position + Vector3.UP * 0.06; var q := PhysicsRayQueryParameters3D.create(eye, eye + (at - eye).normalized() * PlayerInteraction.REACH, Layers.INTERACT); q.collide_with_areas = true; var r := space.intersect_ray(q)
						if r.is_empty() or r.collider != item.get(&"focus"): continue
						var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, r.position, Layers.SOLID))
						if wall.is_empty(): ok += 1; break
				worst = mini(worst, ok); item.free()
			if hands.size() < 2 or worst < 2: bad += 1; list.append("%s in %s at %s: %d places, %d with the hardest item" % [m.name, room.room_id if room else &"no room", m.global_position.snappedf(0.01), hands.size(), worst])
		print("REACH %s: %d of %d points are good%s" % [id, map.objective_points.size() - list.size(), map.objective_points.size(), "" if list.is_empty() else "\nREACH   " + "\nREACH   ".join(list)])
		Game.map = null; map.free(); await get_tree().process_frame
	set_meta(&"exit_code", 1 if bad else 0)

func _make(kind: String) -> Node3D:
	if Game.Warmup.Recovery.PROMPTS.has(kind): var o := Game.Warmup.Recovery.new(); o.what = kind; return o
	var n: Node3D = (load("res://interact/mission_item.tscn") as PackedScene).instantiate(); n.set(&"kind", kind); return n
