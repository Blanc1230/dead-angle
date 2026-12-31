class_name WeaponView
extends RefCounted
## Typed access to one weapon scene (see the weapon scene contract). Every part moves by transform only.
const PARTS: Array[StringName] = [&"Body", &"Bolt", &"Slide", &"Pump", &"ChargingHandle", &"Trigger", &"Selector", &"Magazine", &"Round", &"ShellLifter", &"Shell", &"Stock"]
var root: Node3D
var data: WeaponData
var stand_in := false
var part: Dictionary = {}       ## StringName -> Node3D
var rest: Dictionary = {}       ## StringName -> rest Transform3D in the parent of the part
var home: Dictionary = {}       ## StringName -> rest Transform3D in weapon space
var _back: Dictionary = {}      ## StringName -> weapon +Z expressed in the parent of the part
var muzzle := Transform3D(Basis(), Vector3(0, 0.05, -0.4))
var eject := Transform3D(Basis(), Vector3(0.02, 0.05, -0.05))
var sight := Transform3D(Basis(), Vector3(0, 0.1, 0))
var grip_r := Transform3D()
var grip_l := Transform3D(Basis(), Vector3(0, 0, -0.25))
var mag_well := Transform3D()
var light_mount := Transform3D()
var pivot := Vector3(0, 0, 0.2) ## where the shoulder (or the wrists) holds the weapon
var bolt_travel := 0.06
var pump_travel := 0.09
var trigger_deg := 14.0
var mag_drop := Vector3(0, -0.2, 0)
var pose_r: StringName = &"rifle_grip"
var pose_l: StringName = &"handguard"
var grip_on_pump := false
var bolt := 0.0; var pump := 0.0
static func path_of(id: StringName) -> String: return "res://assets/weapons/%s/%s.tscn" % [id, id]
static func build(d: WeaponData) -> WeaponView:
	var v := WeaponView.new(); v.data = d
	var scene: PackedScene = d.model
	if scene == null and ResourceLoader.exists(path_of(d.id)): scene = load(path_of(d.id))
	if scene: v.root = scene.instantiate()
	else: v.root = DevStandIn.weapon(d); v.stand_in = true
	v._index(); return v
func _index() -> void:
	for n in PARTS:
		var p := root.find_child(n, true, false) as Node3D
		if p == null: continue
		part[n] = p; rest[n] = p.transform; home[n] = _rel(p)
		_back[n] = _rel(p.get_parent() as Node3D).basis.orthonormalized().inverse() * Vector3.BACK
	muzzle = _marker(&"Muzzle", muzzle); eject = _marker(&"Eject", eject); sight = _marker(&"SightLine", sight)
	grip_r = _marker(&"GripR", grip_r); grip_l = _marker(&"GripL", grip_l); light_mount = _marker(&"LightMount", muzzle)
	mag_well = _marker(&"MagWell", home.get(&"Magazine", home.get(&"ShellLifter", Transform3D())))
	var gl := root.find_child("GripL", true, false); grip_on_pump = gl != null and part.has(&"Pump") and (part[&"Pump"] as Node).is_ancestor_of(gl)
	bolt_travel = root.get_meta(&"bolt_travel", 0.035 if part.has(&"Slide") else 0.06); pump_travel = root.get_meta(&"pump_travel", 0.09)
	trigger_deg = root.get_meta(&"trigger_deg", 14.0); mag_drop = root.get_meta(&"mag_drop", mag_drop)
	pose_r = root.get_meta(&"hand_pose_r", &"pistol_grip" if part.has(&"Slide") else &"rifle_grip"); pose_l = root.get_meta(&"hand_pose_l", _default_left())
	# the pivot sits at the butt; a pistol turns around the wrists
	pivot = Vector3(0, muzzle.origin.y * 0.4, maxf(data.length_m - absf(muzzle.origin.z), 0.09))
	ViewShading.prepare(self)
func _default_left() -> StringName:
	if part.has(&"Slide"): return &"pistol_support"
	return &"pump" if part.has(&"Pump") else &"handguard"
func _marker(n: StringName, fallback: Transform3D) -> Transform3D:
	var m := root.find_child(n, true, false) as Node3D
	return _rel(m).orthonormalized() if m else fallback
func _rel(n: Node3D) -> Transform3D:
	var t := Transform3D()
	while n and n != root: t = n.transform * t; n = n.get_parent() as Node3D
	return t
func has(n: StringName) -> bool: return part.has(n)
func action() -> StringName: return &"Slide" if part.has(&"Slide") else &"Bolt"
## 0 closed .. 1 fully rearward.
func set_bolt(f: float) -> void:
	bolt = f; _slide(action(), f * bolt_travel)
func set_pump(f: float) -> void:
	pump = f; _slide(&"Pump", f * pump_travel)
func set_charging(f: float) -> void: _slide(&"ChargingHandle", f * bolt_travel)
func _slide(n: StringName, metres: float) -> void:
	if part.has(n): (part[n] as Node3D).position = (rest[n] as Transform3D).origin + (_back[n] as Vector3) * metres
func set_trigger(f: float) -> void: _turn(&"Trigger", deg_to_rad(trigger_deg) * f)
func set_selector(rad: float) -> void: _turn(&"Selector", rad)
func _turn(n: StringName, rad: float) -> void:
	if part.has(n): (part[n] as Node3D).transform = (rest[n] as Transform3D) * Transform3D(Basis(Vector3.RIGHT, rad), Vector3.ZERO)
## Places a part by its transform in weapon space.
func place(n: StringName, xf: Transform3D) -> void:
	if part.has(n): var p := part[n] as Node3D; p.transform = _rel(p.get_parent() as Node3D).affine_inverse() * xf
func reset_part(n: StringName) -> void:
	if part.has(n): (part[n] as Node3D).transform = rest[n]
func show_part(n: StringName, on: bool) -> void:
	if part.has(n): (part[n] as Node3D).visible = on
func left_grip() -> Transform3D:
	if not part.has(&"Pump"): return grip_l
	return Transform3D(grip_l.basis, grip_l.origin + Vector3(0, 0, pump * pump_travel))
