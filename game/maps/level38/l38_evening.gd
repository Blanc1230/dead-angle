extends Node
## Keeps the city in view (the towers stand up to 3 km away, further than the player's camera normally draws) and keeps the sun cheap:
## of a door only the leaf throws a shadow, its frame stands inside a wall that already does. Curtains let the sun glow through:
## the moving cloth casts nothing, a still panel just behind it does and follows when somebody draws it.
const FAR := 5000.0
var _cloth: Array[Node3D] = []
var _panel: Array[MeshInstance3D] = []
func _ready() -> void:
	await get_tree().process_frame
	for d in get_parent().get(&"doors") + get_parent().find_children("LockedDoor*", "", true, false):
		for m: MeshInstance3D in (d as Node).find_children("*", "MeshInstance3D", true, false):
			if m.mesh and (m.get_parent() == d or m.mesh.get_aabb().size.y < 1.2): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c: Node3D in get_parent().find_children("Curtain*", "Node3D", true, false):
		var m := c.get_node_or_null(^"Cloth") as MeshInstance3D
		if m == null: continue
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var p := MeshInstance3D.new(); p.mesh = BoxMesh.new(); p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; c.add_child(p); _cloth.append(c); _panel.append(p)
func _process(_delta: float) -> void:
	var c := get_viewport().get_camera_3d()
	if c and c.far < FAR: c.far = FAR
	for i in _cloth.size():
		var g: float = _cloth[i].get(&"gathered"); if _panel[i].get_meta(&"g", -1.0) == g: continue
		var s: Vector2 = _cloth[i].get(&"size"); var w := s.x * (1.0 - 0.8 * g); _panel[i].set_meta(&"g", g); _panel[i].scale = Vector3(w, s.y, 0.004); _panel[i].position = Vector3(float(_cloth[i].get(&"gather_side")) * (s.x - w) * 0.5, float(_cloth[i].get(&"track_height")) - s.y * 0.5, _side(_cloth[i]) * 0.17)
## Which side of the cloth the room is on: away from the sun.
func _side(c: Node3D) -> float:
	var sun := get_parent().get_node_or_null(^"Sun") as Node3D; return -signf(c.global_basis.z.dot(sun.global_basis.z)) if sun else 1.0
