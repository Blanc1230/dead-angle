class_name TrainingTarget
extends Node3D
## Hinged steel silhouette: falls when hit in the right place, stands up again after a while.
signal downed(target: TrainingTarget, zone: StringName)
const REACH := deg_to_rad(82.0)
const STOP_SPEED := 8.4                          ## rad/s with which a falling plate meets its stop
const HEAD := Vector2(0.075, 0.24)              ## half width, height
const BODY := Vector2(0.225, 0.66)
const HITS := 16
const BASE_HEIGHT := 0.62                        ## hinge height; the plate covers chest and head of a person
var alive := true                                ## up and shootable
var health := 60.0
var stays_down := false                          ## in the house run a target counts once
var _plate: Node3D
var _tilt := 0.0
var _speed := 0.0
var _timer := 0.0
var _paint: ShaderMaterial
var _hits: Array[Vector4] = []                   ## fresh marks on the paint, oldest first
var _swing := Spring3.new(260.0, 6.0)

func _ready() -> void:
	var frame := _material(Color(0.13, 0.14, 0.13), 0.55, 0.5); _paint = ShaderMaterial.new(); _paint.shader = preload("res://mission/target_plate.gdshader")
	for i in HITS: _hits.append(Vector4.ZERO)
	_paint.set_shader_parameter(&"hits", _hits); _paint.set_shader_parameter(&"seed", randf() * 60.0)
	_box(self, Vector3(0, 0.012, 0.05), Vector3(0.52, 0.024, 0.62), frame, true)
	for x: float in [-0.1, 0.1]:
		_box(self, Vector3(x, BASE_HEIGHT * 0.5, 0.045), Vector3(0.04, BASE_HEIGHT, 0.04), frame, true)
		_rod(Vector3(x, 0.03, 0.31), Vector3(x, BASE_HEIGHT * 0.62, 0.055), 0.012, frame)
	_rod(Vector3(-0.185, BASE_HEIGHT, 0.02), Vector3(0.185, BASE_HEIGHT, 0.02), 0.016, frame)
	_plate = Node3D.new(); _plate.position.y = BASE_HEIGHT; add_child(_plate)
	var mi := MeshInstance3D.new(); mi.mesh = _silhouette(); mi.material_override = _paint; _plate.add_child(mi)
	for x: float in [-0.1, 0.1]: _box(_plate, Vector3(x, 0.03, 0.013), Vector3(0.05, 0.09, 0.012), frame, false)      # hinge straps
	_zone(&"torso", 1.0, Vector3(BODY.x * 1.9, BODY.y, 0.03), BODY.y * 0.5); _zone(&"head", 4.0, Vector3(HEAD.x * 2.0, HEAD.y, 0.03), BODY.y + HEAD.y * 0.5)

func _zone(zone: StringName, factor: float, size: Vector3, y: float) -> void:
	var h := Hitbox.new(); h.zone = zone; h.multiplier = factor; h.owner_body = self; h.set_meta(&"surface", &"metal")
	var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = size; c.shape = b; h.position.y = y; h.add_child(c); _plate.add_child(h)

func aim_point() -> Vector3: return _plate.global_transform * Vector3(0, BODY.y * 0.6, 0)
func chest_position() -> Vector3: return aim_point()
func head_position() -> Vector3: return _plate.global_transform * Vector3(0, BODY.y + HEAD.y * 0.5, 0)

func take_damage(info: DamageInfo) -> void:
	var at := _plate.to_local(info.position)
	if absf(at.z) < 0.08: _hits.pop_front(); _hits.append(Vector4(at.x, at.y, randf_range(0.014, 0.024), 1.0)); _paint.set_shader_parameter(&"hits", _hits)
	if not alive: return
	health -= info.amount; _swing.impulse(Vector3(clampf(info.amount * 0.02, 0.2, 1.6), 0, 0))
	if health > 0.0: return
	fall(randf_range(5.0, 8.0)); downed.emit(self, info.zone)

## Lies down for `seconds`; for ever when it stays down. Without a number it has been lying all along: nothing falls and nothing is heard.
func fall(seconds := INF) -> void:
	alive = false; _speed = 5.5; _timer = INF if stays_down else seconds
	if seconds == INF: _tilt = REACH; _speed = 0.0
func stand_up() -> void: _timer = 0.0

func _physics_process(delta: float) -> void:
	if not alive:
		if _timer > 0.0:
			_timer -= delta; _speed += 14.0 * delta; _tilt += _speed * delta
			if _tilt >= REACH:
				if _speed > 1.2: AudioDirector.play_at(&"steel_fall", _plate.global_position, linear_to_db(_speed / STOP_SPEED), randf_range(0.56, 0.62))      # lighter sheet metal, slowed down to the weight of a plate
				_tilt = REACH; _speed = -_speed * 0.22 if _speed > 1.2 else 0.0
		else:
			_tilt = move_toward(_tilt, 0.0, 2.4 * delta)
			if _tilt == 0.0: alive = true; health = 60.0; _swing.impulse(Vector3(-0.5, 0, 0)); AudioDirector.play(&"steel_lock", _plate.global_position)
	_plate.rotation.x = -(_tilt + _swing.step(delta).x)

func _silhouette() -> ArrayMesh:
	var half := PackedVector2Array([Vector2(BODY.x * 0.72, 0), Vector2(BODY.x, BODY.y * 0.42), Vector2(BODY.x, BODY.y * 0.80), Vector2(BODY.x * 0.62, BODY.y), Vector2(HEAD.x * 0.82, BODY.y + 0.012), Vector2(HEAD.x, BODY.y + HEAD.y * 0.35), Vector2(HEAD.x, BODY.y + HEAD.y * 0.72), Vector2(HEAD.x * 0.55, BODY.y + HEAD.y)])
	var outline := half.duplicate()
	for i in range(half.size() - 1, -1, -1): outline.append(half[i] * Vector2(-1, 1))
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var flat := Geometry2D.triangulate_polygon(outline); const D := 0.006
	for side: float in [-1.0, 1.0]:
		st.set_normal(Vector3(0, 0, side))
		for i in range(0, flat.size(), 3):
			var tri := [flat[i], flat[i + 1], flat[i + 2]]
			var a := outline[tri[0]]; var b := outline[tri[1]]; var c := outline[tri[2]]
			if ((b - a).cross(c - a) > 0.0) == (side > 0.0): tri.reverse()      # front faces are clockwise
			for k: int in tri: st.set_uv(outline[k]); st.add_vertex(Vector3(outline[k].x, outline[k].y, side * D))
	for i in outline.size():
		var a := outline[i]; var b := outline[(i + 1) % outline.size()]; var n := Vector3(b.y - a.y, a.x - b.x, 0).normalized(); st.set_normal(n)
		for v: Vector3 in [Vector3(a.x, a.y, -D), Vector3(a.x, a.y, D), Vector3(b.x, b.y, D), Vector3(a.x, a.y, -D), Vector3(b.x, b.y, D), Vector3(b.x, b.y, -D)]: st.add_vertex(v)
	return st.commit()

func _box(parent: Node3D, p: Vector3, s: Vector3, m: Material, solid: bool) -> void:
	var mi := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = s; mi.mesh = b; mi.material_override = m; mi.position = p; parent.add_child(mi)
	if not solid: return
	var body := StaticBody3D.new(); body.collision_layer = Layers.WORLD; body.collision_mask = 0; body.set_meta(&"surface", &"metal"); mi.add_child(body)
	var c := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = s; c.shape = bs; body.add_child(c)

func _rod(a: Vector3, b: Vector3, r: float, m: Material) -> void:
	var mi := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = a.distance_to(b); c.radial_segments = 14; c.rings = 1; mi.mesh = c; mi.material_override = m
	var up := (b - a).normalized(); var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.UP).normalized(); mi.transform = Transform3D(Basis(side, up, side.cross(up)), (a + b) * 0.5); add_child(mi)

static func _material(c: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = metal; return m
