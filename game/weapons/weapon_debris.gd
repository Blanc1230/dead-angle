class_name WeaponDebris
extends Node3D
## Pool of dropped magazines. They fall, bounce, make a sound the AI can hear, then freeze where they lie.
const COUNT := 5
class Piece extends RigidBody3D:
	var age := 0.0; var knocked := false; var kind: StringName; var visual: Node3D; var shape := CollisionShape3D.new()
	func _init() -> void:
		collision_layer = 0; collision_mask = Layers.WORLD | Layers.DOOR | Layers.GLASS | Layers.PROP; continuous_cd = true; contact_monitor = true; max_contacts_reported = 1
		shape.shape = BoxShape3D.new(); add_child(shape); freeze = true; visible = false; mass = 0.18; angular_damp = 0.6; linear_damp = 0.05
		var m := PhysicsMaterial.new(); m.friction = 0.7; m.bounce = 0.18; physics_material_override = m; body_entered.connect(_touch)
	func _touch(other: Node) -> void:
		if knocked: return
		var s := Surface.of(other); var soft := s in WeaponSounds.SOFT; knocked = true; Events.noise.emit(global_position, 2.0 if soft else 6.0, &"object", null)
		AudioDirector.play(&"mag_drop_soft" if soft else (StringName("mag_drop_" + String(s)) if s in [&"wood", &"metal"] else &"mag_drop_hard"), global_position)
	func _physics_process(delta: float) -> void:
		age += delta
		if age > 1.0 and (sleeping or linear_velocity.length() < 0.03) or age > 6.0: freeze = true; set_physics_process(false)
var _pieces: Array[Piece] = []
var _next := 0
var _models: Dictionary = {}
## Lives beside the player in the world, so it never moves with the camera.
func attach(by: Node) -> void:
	var p := by.get_parent()
	if p: p.add_child.call_deferred(self)
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	for i in COUNT: var q := Piece.new(); q.name = "Magazine%d" % i; add_child(q); q.set_physics_process(false); _pieces.append(q)
func drop(kind: StringName, source: Node3D, at: Transform3D, velocity: Vector3, loaded := false) -> void:
	if _pieces.is_empty(): return
	var p := _pieces[_next]; _next = (_next + 1) % COUNT
	if p.kind != kind:
		if p.visual: p.visual.queue_free()
		p.kind = kind; p.visual = ViewShading.world_copy(source); p.add_child(p.visual)
		var b := ViewShading.bounds(source); (p.shape.shape as BoxShape3D).size = b.size.max(Vector3(0.01, 0.01, 0.01)); p.shape.position = b.get_center(); p.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM; p.center_of_mass = b.get_center()
	var top := p.visual.find_child("Round", false, false) as Node3D
	if top: top.visible = loaded      # an empty magazine shows its follower
	p.freeze = false; p.visible = true; p.age = 0.0; p.knocked = false; p.global_transform = at.orthonormalized(); p.reset_physics_interpolation()
	p.linear_velocity = velocity; p.angular_velocity = at.basis * Vector3(randf_range(-2.5, -0.8), randf_range(-0.8, 0.8), randf_range(-1.2, 1.2)); p.sleeping = false; p.set_physics_process(true)
func active_count() -> int: return _pieces.filter(func(p: Piece) -> bool: return p.visible).size()
