class_name PhysicsProp
extends RigidBody3D
## Light loose object. Sleeps as soon as it can; only a limited number may be awake at once.
@export_enum("custom", "bottle", "can", "carton", "bin", "mug", "tray", "book") var kind: String = "can"
@export var mesh: Mesh                              ## only for custom without own children: collision comes from its bounds
@export var surface: StringName = &""
const KINDS := {
	"bottle": [0.45, &"glass", Vector2(0.036, 0.29), &"knock_glass"], "can": [0.05, &"metal", Vector2(0.033, 0.122), &"knock_metal"], "carton": [0.7, &"paper", Vector3(0.38, 0.27, 0.29), &"knock_paper"],
	"bin": [0.9, &"metal", Vector2(0.115, 0.30), &"knock_metal"], "mug": [0.32, &"tile", Vector2(0.041, 0.095), &"knock_ceramic"], "tray": [0.35, &"metal", Vector3(0.30, 0.045, 0.22), &"knock_metal"], "book": [0.6, &"paper", Vector3(0.155, 0.032, 0.225), &"knock_paper"],
}
const BRITTLE := {&"glass": Vector2(2.4, 4.2), &"tile": Vector2(3.2, 5.0)}      ## speed of a blow that breaks it: a thin glass or plate, a piece of more than half a kilogram
const MAX_AWAKE := 20
static var _awake: Array[PhysicsProp] = []
static var _meshes := {}
var _sound: StringName = &"knock_paper"
var _prev := Vector3.ZERO
var _still := 0.0
var _cool := 0.0
var _by: Node                                        ## who set it in motion, blamed for the noise
var _brittle := INF
var _broken := false
var _listed := false

func _init() -> void:
	collision_layer = Layers.PROP; collision_mask = Layers.SOLID | Layers.PLAYER | Layers.ENEMY; contact_monitor = true; max_contacts_reported = 2; continuous_cd = true; angular_damp = 0.6; linear_damp = 0.05
func _ready() -> void:
	var s: Shape3D; var own := get_children().any(func(n: Node) -> bool: return n is CollisionShape3D)      # a finished scene that only borrows the behaviour
	if own: kind = "custom"
	if own: pass
	elif kind == "custom":
		if mesh == null: push_error("PhysicsProp %s has no mesh" % get_path()); return
		var a := mesh.get_aabb(); var b := BoxShape3D.new(); b.size = a.size.max(Vector3.ONE * 0.01); s = b; var cs := CollisionShape3D.new(); cs.shape = s; cs.position = a.get_center(); add_child(cs); center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; center_of_mass = a.get_center() * Vector3(1, 0.8, 1)
	else:
		var d: Array = KINDS[kind]; mass = d[0]; surface = d[1] if surface == &"" else surface; _sound = d[3]; var cs := CollisionShape3D.new()
		if d[2] is Vector2: var c := CylinderShape3D.new(); c.radius = d[2].x; c.height = d[2].y; s = c; cs.position.y = d[2].y * 0.5
		else: var b := BoxShape3D.new(); b.size = d[2]; s = b; cs.position.y = d[2].y * 0.5
		cs.shape = s; add_child(cs); center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; center_of_mass = Vector3(0, cs.position.y * 0.8, 0)
		if not _meshes.has(kind): _meshes[kind] = _model(kind)
		mesh = _meshes[kind]
	if own and surface == &"" and has_meta(&"surface"): surface = get_meta(&"surface")
	if kind == "custom": _sound = StringName("knock_" + String(surface if surface != &"" else &"plastic"))
	if own and BRITTLE.has(surface): _brittle = BRITTLE[surface].x if mass < 0.5 else BRITTLE[surface].y
	elif kind == "bottle": _brittle = 4.2
	elif kind == "mug": _brittle = 5.0
	set_meta(&"surface", surface if surface != &"" else &"plastic"); var pm := PhysicsMaterial.new(); pm.friction = 0.55; pm.bounce = 0.16; physics_material_override = pm
	if mesh and not own: var mi := MeshKit.instance(mesh, self); mi.visibility_range_end = 26.0; mi.visibility_range_end_margin = 2.0
	sleeping = true

func _exit_tree() -> void: _awake.erase(self)
func _wake(v: Vector3) -> void:
	if v.length_squared() > 0.01: _still = 0.0            # otherwise only a neighbour woke it: things that lie against each other must fall asleep together, or they wake each other for ever
	_listed = true; _awake.append(self)
	if _awake.size() > MAX_AWAKE: _awake[0]._rest()
func _rest() -> void:
	linear_velocity = Vector3.ZERO; angular_velocity = Vector3.ZERO; sleeping = true; _prev = Vector3.ZERO; _listed = false; _awake.erase(self)
static func awake_count() -> int: return _awake.size()

## Force from a person or a door. velocity is the speed of whatever pushes.
func push(by: Node, velocity: Vector3) -> void: _by = by; _still = 0.0; sleeping = false; apply_central_impulse((velocity * 1.15 - linear_velocity).limit_length(3.0) * mass * 0.6); apply_torque_impulse(Vector3.UP.cross(velocity) * mass * 0.012)
func hit_by_bullet(at: Vector3, dir: Vector3, impulse: float) -> void:
	if is_finite(_brittle): _burst(dir); return
	sleeping = false; apply_impulse(dir * minf(impulse * 0.8, mass * 5.5) + Vector3.UP * mass * 0.7, at - global_position)

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if not _listed: _wake(state.linear_velocity)
	if state.linear_velocity.length_squared() > 100.0: state.linear_velocity = state.linear_velocity.limit_length(10.0)      # nothing this light becomes a projectile
	if state.angular_velocity.length_squared() > 900.0: state.angular_velocity = state.angular_velocity.limit_length(30.0)
	var v := state.linear_velocity; var dt := state.step; _cool -= dt
	if state.get_contact_count() > 0:
		var jolt := (v - _prev - state.total_gravity * dt).length()
		if jolt > 0.55 and _cool <= 0.0: _cool = 0.07; _knock.call_deferred(jolt)
		state.angular_velocity *= 1.0 - minf(2.2 * dt, 0.5)      # rolling resistance
		if v.length_squared() < 0.012 and state.angular_velocity.length_squared() < 0.25:
			_still += dt
			if _still > 0.30: _rest.call_deferred()
		else: _still = 0.0
	_prev = v
func _knock(jolt: float) -> void:
	if _broken: return
	if jolt > _brittle: _burst(_prev); return
	AudioDirector.play(_sound, global_position, linear_to_db(clampf(jolt / 4.0, 0.06, 1.0)), 0.08)
	if jolt > 1.2: Events.noise.emit(global_position, clampf(jolt * 2.4, 2.5, 13.0), &"object", _culprit())
func _culprit() -> Node:
	if is_instance_valid(_by): return _by
	var p := Game.player as Node3D; return p if p and p.global_position.distance_squared_to(global_position) < 2.6 else null
func _burst(dir: Vector3) -> void:
	if _broken: return
	_broken = true; var c := global_transform * center_of_mass; Fx.glass_burst(Transform3D(global_basis, c), Vector2(0.16, 0.16), dir if dir.length() > 0.1 else Vector3.UP); AudioDirector.play(&"glass_shatter", c, -13.0); Events.noise.emit(c, 14.0, &"object", _by); visible = false; set_deferred(&"freeze", true); collision_layer = 0; collision_mask = 0; _awake.erase(self)

static func _pv(a: Array) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in range(0, a.size(), 2): o.append(Vector2(a[i], a[i + 1]))
	return o
static func _model(k: String) -> ArrayMesh:
	var m := MeshKit.new(); var up := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
	match k:
		"can": m.use(Hardware.get_mat(&"can")).lathe(up, _pv([0, 0.004, 0.022, 0.003, 0.0245, 0.0, 0.027, 0.001, 0.033, 0.010, 0.033, 0.106, 0.0265, 0.1165]), 28); m.use(Hardware.get_mat(&"polished")).lathe(up, _pv([0.0265, 0.1165, 0.0275, 0.1195, 0.0262, 0.122, 0.0245, 0.1165, 0, 0.1165]), 28); m.box(Vector3(0.004, 0.1178, 0), Vector3(0.021, 0.0010, 0.013), 0.0004)
		"bottle":
			m.use(Hardware.get_mat(&"bottle_glass")).lathe(up, _pv([0, 0.010, 0.026, 0.002, 0.033, 0.0, 0.036, 0.004, 0.036, 0.165, 0.033, 0.186, 0.021, 0.212, 0.0145, 0.232, 0.0135, 0.272, 0.0155, 0.273, 0.0155, 0.284, 0.0130, 0.288, 0.0105, 0.288]), 28); m.use(Hardware.get_mat(&"paper")).lathe(up, _pv([0.0363, 0.060, 0.0363, 0.140]), 28); m.use(Hardware.get_mat(&"steel_dark")).lathe(up, _pv([0.0160, 0.276, 0.0160, 0.290, 0.0150, 0.292, 0, 0.292]), 20)
		"mug":
			m.use(Hardware.get_mat(&"enamel")).lathe(up, _pv([0, 0.003, 0.030, 0.003, 0.031, 0.0, 0.034, 0.0, 0.040, 0.006, 0.041, 0.093, 0.0396, 0.095, 0.0372, 0.093, 0.0365, 0.012, 0.030, 0.007, 0, 0.007]), 30); var p := PackedVector3Array()
			for i in 11: var a := -PI * 0.5 + PI * i / 10.0; p.append(Vector3(0.038 + cos(a) * 0.026, 0.050 + sin(a) * 0.028, 0))
			m.sweep(p, 0.0055, 0.0036, Vector3.BACK, 10)
		"bin": m.use(Hardware.get_mat(&"grey_plastic")).lathe(up, _pv([0, 0.003, 0.093, 0.0, 0.096, 0.003, 0.114, 0.292, 0.1165, 0.294, 0.1165, 0.299, 0.1135, 0.300, 0.112, 0.292, 0.094, 0.008, 0, 0.008]), 36)
		"carton":
			var c: Vector3 = KINDS.carton[2]; m.use(Hardware.get_mat(&"card")).box(Vector3(0, c.y * 0.5, 0), c, 0.003, 2)
			for s: float in [-1.0, 1.0]: m.box(Vector3(0, c.y + 0.0012, s * c.z * 0.25), Vector3(c.x - 0.004, 0.0032, c.z * 0.5 - 0.0035), 0.0012)
			m.use(Hardware.get_mat(&"paper")).box(Vector3(0, c.y + 0.0030, 0), Vector3(c.x + 0.0012, 0.0006, 0.048), 0.0001); m.box(Vector3(0.09, c.y * 0.55, c.z * 0.5 + 0.0003), Vector3(0.10, 0.07, 0.0008), 0.0001)
			for s: float in [-1.0, 1.0]: m.box(Vector3(s * (c.x * 0.5 + 0.0003), c.y - 0.03, 0), Vector3(0.0008, 0.062, 0.048), 0.0001)
		"tray":
			var c: Vector3 = KINDS.tray[2]; m.use(Hardware.get_mat(&"steel")).box(Vector3(0, 0.002, 0), Vector3(c.x - 0.02, 0.0016, c.z - 0.02), 0.0006)
			for s: float in [-1.0, 1.0]:
				m.xf = Transform3D(Basis(Vector3.BACK, -s * 0.24), Vector3(s * (c.x * 0.5 - 0.006), c.y * 0.5, 0)); m.box(Vector3.ZERO, Vector3(0.0014, c.y, c.z - 0.01), 0.0005); m.xf = Transform3D(Basis(Vector3.RIGHT, s * 0.24), Vector3(0, c.y * 0.5, s * (c.z * 0.5 - 0.006))); m.box(Vector3.ZERO, Vector3(c.x - 0.01, c.y, 0.0014), 0.0005); m.xf = Transform3D.IDENTITY
				m.box(Vector3(s * c.x * 0.5, c.y, 0), Vector3(0.012, 0.0022, c.z), 0.0008); m.box(Vector3(0, c.y, s * c.z * 0.5), Vector3(c.x, 0.0022, 0.012), 0.0008)
		"book":
			var c: Vector3 = KINDS.book[2]; m.use(Hardware.get_mat(&"paper")).box(Vector3(0.003, c.y * 0.5, 0), Vector3(c.x - 0.010, c.y - 0.006, c.z - 0.008), 0.0006); m.use(Hardware.get_mat(&"cloth_olive"))
			for y: float in [0.0015, c.y - 0.0015]: m.box(Vector3(0, y, 0), Vector3(c.x, 0.003, c.z), 0.0010)
			m.box(Vector3(-c.x * 0.5 + 0.0015, c.y * 0.5, 0), Vector3(0.004, c.y, c.z), 0.0018, 2)
	return m.build()
