extends RefCounted
## Training-only parts of the assembly: paper that counts its hits, and the screens on the firing line that show them.
const SHEETS := {"target_paper_threat": [Vector2(0.4625, 0.74), 1.29, 0], "target_paper_rings": [Vector2(0.46, 0.46), 1.43, 1], "target_paper_civilian": [Vector2(0.4625, 0.74), 1.29, 2]}
func build(mr: MapRoot, ents: Dictionary, _geo: RefCounted, own: Callable) -> void:
	var script: Script = load("res://maps/training/paper_target.gd"); var root := mr.get_node("Interactive"); var bench := 0
	for e: Dictionary in ents.get("props", []):
		if not (e.id is String) or not SHEETS.has(e.id): continue
		var spec: Array = SHEETS[e.id]; var size: Vector2 = spec[0]; var b := StaticBody3D.new(); b.set_script(script); b.collision_layer = Layers.WORLD; b.collision_mask = 0; b.set_meta(&"surface", &"paper"); b.set(&"size", size); b.set(&"kind", spec[2])
		var yaw := deg_to_rad(e.get("yaw", 0.0)); b.position = Vector3(e.pos[0], e.pos[1] + float(spec[1]), e.pos[2]) + Vector3(0, 0, -0.042).rotated(Vector3.UP, yaw); b.rotation.y = yaw; own.call(root, b, "Paper")
		var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(size.x, size.y, 0.006); c.shape = s; own.call(b, c, "Shape")
		if not e.has("lane") or int(e.lane) > 2: continue
		# a small screen on the divider of the lane repeats the sheet with its holes
		var at := Vector3(-12.05, 1.36, [18.6, 20.1, 21.6][int(e.lane)] + 0.59) if int(e.lane) < 2 else Vector3(-12.05, 1.36, 22.25)
		var n := Node3D.new(); n.position = at; n.rotation = Vector3(deg_to_rad(8.0), deg_to_rad(58.0), 0); own.call(root, n, "Spotter%d" % (bench + 1)); bench += 1
		var housing := MeshInstance3D.new(); var hb := BoxMesh.new(); hb.size = Vector3(0.27, 0.36, 0.028); housing.mesh = hb; housing.material_override = load("res://materials/plastic_black.tres"); own.call(n, housing, "Housing")
		var arm := MeshInstance3D.new(); var ab := CylinderMesh.new(); ab.top_radius = 0.011; ab.bottom_radius = 0.011; ab.height = 0.30; arm.mesh = ab; arm.position = Vector3(0, -0.30, 0.02); arm.material_override = load("res://materials/steel_black.tres"); own.call(n, arm, "Arm")
		var face := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.24, 0.33); face.mesh = q; face.position = Vector3(0, 0, -0.0146); face.rotation.y = PI; face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; own.call(n, face, "Face")
		var digits := Label3D.new(); digits.pixel_size = 0.00045; digits.font_size = 64; digits.outline_size = 0; digits.modulate = Color(0.91, 0.89, 0.85); digits.position = Vector3(0, -0.143, -0.0152); digits.rotation.y = PI; digits.text = "0 / 0"; own.call(n, digits, "Digits")
		b.set(&"screen", face); b.set(&"digits", digits)
