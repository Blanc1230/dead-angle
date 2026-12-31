class_name Curtain
extends Node3D
## Cloth on a track. Origin on the floor in the middle of the track, cloth in the XY plane. It blocks sight,
## never movement or bullets. Bodies press into it and bullets send a ripple through it, all in the vertex shader.
@export var size := Vector2(2.4, 1.85)
@export var track_height := 2.15
@export var tint := Color(0.42, 0.50, 0.47)
@export_range(0.0, 1.0) var gathered := 0.0
@export_enum("left:-1", "right:1") var gather_side := -1
@export var net_height := 0.32                   ## open mesh along the top, as on ward curtains
@export_range(0.0, 1.0) var translucency := 0.35
@export var interactive := true
@export var show_track := true
const STEPS := 14
var _mat := ShaderMaterial.new()
var _body: StaticBody3D
var _shape := BoxShape3D.new()
var _shape_node: CollisionShape3D
var _focus: Interactable
var _focus_node: CollisionShape3D
var _bodies: Array[Node3D] = []
var _press: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
var _side := {}                                   ## body -> side it came from
var _slot := {}
var _vel := PackedFloat32Array([0, 0, 0])
var _shots: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
var _holes: Array[Vector4] = []
var _shot_i := 0
var _clock := 10.0
var _quiet := 0.0
var _goal := 0.0
var _rustle := 0.0

func _ready() -> void:
	_goal = gathered; _mat.shader = load("res://shaders/fx_curtain.gdshader"); _mat.set_shader_parameter(&"weave", load("res://fx/tex/puff_noise.png"))
	for k: Array in [[&"tint", tint], [&"size", size], [&"pleats", roundf(size.x * 7.5)], [&"side", float(gather_side)], [&"net", net_height], [&"translucency", translucency], [&"gather", gathered]]: _mat.set_shader_parameter(k[0], k[1])
	var m := PlaneMesh.new(); m.size = Vector2.ONE; m.subdivide_width = int(size.x * 7.5) * 7; m.subdivide_depth = STEPS; m.orientation = PlaneMesh.FACE_Z; var mi := MeshInstance3D.new(); mi.name = "Cloth"; mi.mesh = m; mi.material_override = _mat; mi.position.y = track_height; mi.custom_aabb = AABB(Vector3(-size.x * 0.5 - 0.1, -size.y, -0.6), Vector3(size.x + 0.2, size.y + 0.05, 1.2)); add_child(mi)
	if show_track: _track()
	_body = StaticBody3D.new(); _body.name = "Body"; _body.collision_layer = Layers.SOFT; _body.collision_mask = 0; _body.set_meta(&"surface", &"fabric"); _shape_node = CollisionShape3D.new(); _shape_node.shape = _shape; _body.add_child(_shape_node); add_child(_body)
	var a := Area3D.new(); a.name = "Touch"; a.collision_layer = 0; a.collision_mask = Layers.PLAYER | Layers.ENEMY; a.monitorable = false; var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(size.x, size.y, 1.0); cs.shape = bs; a.add_child(cs); a.position.y = track_height - size.y * 0.5; add_child(a)
	a.body_entered.connect(_enter); a.body_exited.connect(func(b: Node3D) -> void: _bodies.erase(b))
	if interactive:
		_focus = Interactable.new(); _focus.name = "Focus"; _focus_node = CollisionShape3D.new(); _focus_node.shape = BoxShape3D.new(); _focus.add_child(_focus_node); add_child(_focus); _focus.used.connect(toggle)
	_fit(); set_process(false)

func _track() -> void:
	var k := MeshKit.new(); var y := track_height + 0.022; k.use(Hardware.get_mat(&"alu")).box(Vector3(0, y, 0), Vector3(size.x + 0.12, 0.022, 0.026), 0.003, 2)
	for i in int(size.x / 0.9) + 2: var x := lerpf(-size.x * 0.5, size.x * 0.5, i / float(int(size.x / 0.9) + 1)); k.box(Vector3(x, y + 0.013, 0), Vector3(0.04, 0.008, 0.034), 0.002)
	k.use(Hardware.get_mat(&"white_plastic"))
	for s: float in [-1.0, 1.0]: k.box(Vector3(s * (size.x * 0.5 + 0.062), y, 0), Vector3(0.008, 0.028, 0.032), 0.002)
	MeshKit.instance(k.build(), self, Transform3D.IDENTITY, false, 25.0)

func _fit() -> void:
	var w := size.x * (1.0 - 0.80 * gathered); var x := gather_side * (size.x - w) * 0.5; _shape.size = Vector3(w, size.y - net_height, 0.05); _shape_node.position = Vector3(x, track_height - net_height - (size.y - net_height) * 0.5, 0)
	if _focus: (_focus_node.shape as BoxShape3D).size = Vector3(maxf(w, 0.35), size.y, 0.25); _focus_node.position = Vector3(x, track_height - size.y * 0.5, 0); _focus.prompt_key = &"PROMPT_CURTAIN_OPEN" if _goal < 0.5 else &"PROMPT_CURTAIN_CLOSE"

func is_drawn() -> bool: return gathered < 0.5
func toggle(by: Node = null) -> void: draw_to(0.0 if _goal > 0.5 else 1.0, by)
func draw_to(g: float, by: Node = null) -> void:
	_goal = clampf(g, 0.0, 1.0); var quiet: bool = by != null and by.get(&"stance") == &"crouch"; _quiet = 1.0 if quiet else 0.0; AudioDirector.play(&"curtain", _shape_node.global_position, -9.0 if quiet else 0.0); Events.noise.emit(_shape_node.global_position, 2.0 if quiet else 6.0, &"object", by); _fit(); set_process(true)

func hit_by_bullet(at: Vector3, dir: Vector3, strength: float) -> void:
	var p := to_local(at); var push := signf((global_basis.inverse() * dir).z); _shots[_shot_i] = Vector4(p.x, track_height - p.y, _clock, 0.055 * strength * push + 0.0001 if push > 0 else 0.055 * strength); _shot_i = (_shot_i + 1) % 4; _mat.set_shader_parameter(&"shot", _shots)
	var w := size.x * (1.0 - 0.80 * gathered); var u := (gather_side * size.x * 0.5 - p.x) / (gather_side * w); if _holes.size() >= 8: _holes.pop_front()
	_holes.append(Vector4(u * size.x, track_height - p.y, randf_range(0.0035, 0.0055), 1.0)); var h := _holes.duplicate(); h.resize(8); _mat.set_shader_parameter(&"holes", h); Fx.impact(at, -dir, &"fabric", null, strength); set_process(true)

func _enter(b: Node3D) -> void:
	if b in _bodies: return
	_bodies.append(b); _side[b] = signf(to_local(b.global_position).z)
	for i in 3:
		if not _slot.values().has(i): _slot[b] = i; break
	set_process(true)

func _process(delta: float) -> void:
	_clock += delta; _mat.set_shader_parameter(&"clock", _clock); var busy := false
	if not is_equal_approx(gathered, _goal): gathered = move_toward(gathered, _goal, delta * (0.45 if _quiet > 0.5 else 0.95)); _mat.set_shader_parameter(&"gather", smoothstep(0.0, 1.0, gathered)); _fit(); busy = true
	var half := size.x * (1.0 - 0.80 * gathered) * 0.5; var mid := gather_side * (size.x * 0.5 - half)
	for b: Variant in _slot.keys():      # may already be freed: an opponent who left the game while touching the cloth
		var i: int = _slot[b]; var want := 0.0; var here: bool = is_instance_valid(b) and b in _bodies
		if here:
			var p := to_local(b.global_position); var s: float = _side[b]; var r := 0.33; var depth := r - p.z * s          # how far the cloth is pushed ahead of the body
			if absf(p.x - mid) < half + 0.15 and depth > 0.0 and depth < 0.62: want = -s * depth; _press[i].x = p.x; _press[i].z = 0.30; _press[i].w = maxf(track_height - p.y - (1.0 if b.get(&"stance") == &"crouch" else 1.55), 0.0)
			elif depth >= 0.62: _side[b] = -s                                                  # through: the cloth drops back behind them
		var f := 220.0 * (want - _press[i].y) - _vel[i] * (22.0 if here else 9.0); _vel[i] += f * delta; _press[i].y += _vel[i] * delta; busy = busy or absf(_press[i].y) > 0.001 or absf(_vel[i]) > 0.01 or here
		if absf(_vel[i]) > 0.6 and here and _rustle <= 0.0: _rustle = 0.7; AudioDirector.play(&"curtain_brush", b.global_position + Vector3.UP, -8.0); Events.noise.emit(b.global_position, 3.0, &"object", b)
		if not here and absf(_press[i].y) < 0.002 and absf(_vel[i]) < 0.02: _slot.erase(b); _side.erase(b); _press[i] = Vector4.ZERO; _vel[i] = 0.0
	_rustle -= delta; _mat.set_shader_parameter(&"press", _press)
	for s in _shots: busy = busy or (s.w > 0.0 and _clock - s.z < 2.5)
	if not busy: set_process(false)
