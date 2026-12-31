class_name UtilityDevice
extends RigidBody3D
## A thrown flash device or decoy. Pooled; reports only through Events, Fx and AudioDirector.
const FUSE := 1.7
const FLASH_RADIUS := 9.0
const DECOY_SECONDS := 9.0
var id: StringName
var thrower: Node
var busy := false
var _age := 0.0
var _landed := -1.0
var _next_call := 0.0
var _visual: Node3D
var _shape := CollisionShape3D.new()
var _led: MeshInstance3D
var _bounces := 0
func _init() -> void:
	collision_layer = 0; collision_mask = Layers.WORLD | Layers.DOOR | Layers.GLASS | Layers.PROP; continuous_cd = true; contact_monitor = true; max_contacts_reported = 2
	add_child(_shape); freeze = true; visible = false; body_entered.connect(_touch)
	var m := PhysicsMaterial.new(); m.friction = 0.6; m.bounce = 0.32; physics_material_override = m
func _ready() -> void: set_physics_process(false)
func launch(kind: StringName, at: Transform3D, velocity: Vector3, spin: Vector3, by: Node) -> void:
	if id != kind or _visual == null:
		if _visual: _visual.queue_free()
		id = kind; _visual = UtilityModels.make(kind); add_child(_visual); _led = null
		var c := CylinderShape3D.new(); c.radius = 0.0195 if kind == &"flash" else 0.032; c.height = 0.11 if kind == &"flash" else 0.028; _shape.shape = c
		mass = 0.24 if kind == &"flash" else 0.12
		if kind == &"decoy": _led = _visual.find_child("Led", false, false); _led.material_override = (_led.mesh.surface_get_material(0) as Material).duplicate()
		var pin := _visual.find_child("Pin", false, false) as Node3D
		if pin: pin.visible = false        # it stays in the thrower's hand
	thrower = by; busy = true; _age = 0.0; _landed = -1.0; _next_call = 0.0; _bounces = 0; linear_damp = 0.05; angular_damp = 0.4
	freeze = false; visible = true; global_transform = at.orthonormalized(); reset_physics_interpolation(); linear_velocity = velocity; angular_velocity = spin; sleeping = false; set_physics_process(true)
func _touch(other: Node) -> void:
	var soft := Surface.of(other) in WeaponSounds.SOFT
	if _bounces < 4: AudioDirector.play(&"device_bounce_soft" if soft else &"device_bounce_hard", global_position, _bounces * -5.0); Events.noise.emit(global_position, (7.0 - _bounces * 1.5) * (0.4 if soft else 1.0), &"object", thrower)
	_bounces += 1
	if _landed < 0.0: _landed = _age; angular_damp = 3.0; linear_damp = 0.9
func _physics_process(delta: float) -> void:
	_age += delta
	if id == &"flash":
		if _age >= FUSE: _detonate()
	else: _call_out()
func _detonate() -> void:
	var p := global_position + Vector3.UP * 0.05; busy = false; set_physics_process(false); freeze = true
	Fx.flash_burst(p); var above := Fx.crumbling_above(p, 4.0); if above.is_finite(): Fx.dust(above, 3.0)
	AudioDirector.play(&"flash_bang", p); Events.flash_detonated.emit(p, FLASH_RADIUS, thrower); Events.noise.emit(p, 65.0, &"object", thrower)
	visible = false
## Irregular taps and scrapes that sound like someone moving, so opponents come to look.
func _call_out() -> void:
	if _landed < 0.0:
		if _age > 8.0: _retire()
		return
	var t := _age - _landed
	if t > DECOY_SECONDS: _retire(); return
	if _led: (_led.material_override as StandardMaterial3D).emission_energy_multiplier = 1.6 if fmod(t, 0.9) < 0.07 else 0.0
	if t < 0.5 or t < _next_call: return
	_next_call = t + randf_range(0.55, 1.5); AudioDirector.play(&"decoy_noise", global_position, 0.0, 0.12); Events.noise.emit(global_position, 18.0, &"decoy", thrower)
func _retire() -> void:
	busy = false; freeze = true; set_physics_process(false)
	if _led: (_led.material_override as StandardMaterial3D).emission_energy_multiplier = 0.0
