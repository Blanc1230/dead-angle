extends Node
## Is it dry indoors? Compares the stored shelter map of a scene with fresh rays and lists rooms the rain can enter.
## tools/gd tool res://qa/tools/world_rain.gd --map=residence
func run() -> void:
	var id := "residence"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--map="): id = a.get_slice("=", 1)
	var m := (load("res://maps/%s/%s.scn" % [id, id]) as PackedScene).instantiate() as MapRoot; add_child(m); for i in 4: await get_tree().physics_frame
	var r := m.find_children("*", "RainSystem", true, false); if r.is_empty(): print("RAIN none in ", id); return
	var rain := r[0] as RainSystem; var im := rain.occlusion; var bad := 0
	if im == null: print("RAIN FAIL no stored shelter map"); set_meta(&"exit_code", 1); return
	var covered := 0; for y in im.get_height(): for x in im.get_width(): covered += int(im.get_pixel(x, y).r > -400.0)
	print("RAIN map %s, %d %% of the cells have a surface" % [im.get_size(), covered * 100 / (im.get_width() * im.get_height())])
	for v in m.rooms:
		if v.exterior: continue
		var n := 0; var wet := 0
		for i in 12: for j in 12: for k in 3:
			var p := v.global_position + (v.size - Vector3(0.4, 0.3, 0.4)) * Vector3((i + 0.5) / 12.0 - 0.5, (k + 0.5) / 3.0 - 0.5, (j + 0.5) / 12.0 - 0.5); n += 1; wet += int(rain.is_exposed(p))
		if wet: bad += 1; print("RAIN FAIL %s: %d of %d points are wet" % [v.room_id, wet, n])
	print("RAIN %s rooms with rain: %d" % [id, bad]); set_meta(&"exit_code", 1 if bad else 0)
