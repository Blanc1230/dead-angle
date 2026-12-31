class_name Skyline extends Node3D
## City around a map. Origin = street level. Turn it with `heading` (degrees, counter-clockwise), never by rotating the node:
## the towers reflect the sky and fade into it, so sky, haze and sun have to turn together.
@export var heading := 0.0
const BLOCK := 92.0
## Metres without buildings around the origin, for a villa outside the city. 0 = the towers start one block away.
@export var free_radius := 0.0
@export_enum("dusk", "night", "predawn") var look := "dusk"
func _ready() -> void:
	rotation.y = deg_to_rad(heading); var sun := sun_direction()
	for c in get_children():
		var m := (c as GeometryInstance3D).material_override as ShaderMaterial
		if m == null: continue
		m.set_shader_parameter(&"sun_dir", sun); m.set_shader_parameter(&"pano_turn", heading / 360.0)
		if free_radius > 0.0:
			m.set_shader_parameter(&"free_radius", free_radius)
			if c is MultiMeshInstance3D: _clear((c as MultiMeshInstance3D))
	var cam := get_viewport().get_camera_3d()
	if cam and cam.far < 4500.0: push_warning("Skyline: camera far plane is %.0f m, the city needs 5000" % cam.far)
func _clear(n: MultiMeshInstance3D) -> void:
	var a := n.multimesh; var keep: PackedInt32Array = []
	for i in a.instance_count:
		var o := a.get_instance_transform(i).origin
		if ((Vector2(o.x, o.z) / BLOCK).floor() + Vector2(0.5, 0.5)).length() * BLOCK > free_radius: keep.append(i) # whole blocks, so no roof parts stay behind
	var b := MultiMesh.new(); b.transform_format = a.transform_format; b.use_custom_data = true; b.mesh = a.mesh; b.instance_count = keep.size()
	for i in keep.size(): b.set_instance_transform(i, a.get_instance_transform(keep[i])); b.set_instance_custom_data(i, a.get_instance_custom_data(keep[i]))
	n.multimesh = b
## Direction towards the sun in world space (Vector3.UP for the looks without a sun).
func sun_direction() -> Vector3: return (get_meta(&"sun_direction", Vector3.UP) as Vector3).rotated(Vector3.UP, deg_to_rad(heading))
## Gives an environment the matching sky, turned the same way.
func apply_to(env: Environment) -> void:
	env.background_mode = Environment.BG_SKY; env.sky = load("res://materials/sky/sky_%s.tres" % look); env.sky_rotation = Vector3(0, deg_to_rad(heading), 0)
