extends CharacterBody3D
## Minimal stand-in for Player with the same published members, so weapons can be tested alone.
var camera := Camera3D.new()
var weapons: WeaponRig
var command := PlayerCommand.new()
var health := 100.0; var max_health := 100.0; var alive := true
var stance: StringName = &"stand"; var lean := 0.0; var step_phase := 0.0
var yaw := 0.0; var pitch := 0.0; var kick_total := Vector2.ZERO; var follow_kick := true
var walk := Vector3.ZERO            ## wanted local velocity
var grounded := true
var vaulting := false
func is_vaulting() -> bool: return vaulting
var hip_fov := 57.0                 ## vertical; 88 degrees horizontal
func _init() -> void:
	collision_layer = Layers.PLAYER; collision_mask = Layers.SOLID; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var c := CollisionShape3D.new(); var s := CapsuleShape3D.new(); s.radius = 0.3; s.height = 1.8; c.shape = s; c.position.y = 0.9; add_child(c)
	camera.position.y = 1.66; camera.fov = 58.0; camera.near = 0.04; add_child(camera); weapons = WeaponRig.new(); camera.add_child(weapons)
func add_view_kick(p: float, y: float) -> void:
	kick_total += Vector2(y, p)
	if follow_kick: yaw += y; pitch += p
func place(p: Vector3, y: float, look_pitch := 0.0) -> void:
	global_position = p; yaw = y; pitch = look_pitch; _aim(); reset_physics_interpolation()
func _aim() -> void: camera.rotation = Vector3(pitch, 0, 0); rotation.y = yaw
## Advances the whole thing by one frame of dt without waiting for the engine.
func advance(dt: float, look := Vector2.ZERO) -> void:
	command.look = look; yaw -= look.x; pitch = clampf(pitch + look.y, -1.5, 1.5); _aim()
	velocity = Basis(Vector3.UP, yaw) * walk
	if walk != Vector3.ZERO: _slide(dt)
	step_phase += Vector2(velocity.x, velocity.z).length() * dt / 0.78
	weapons.tick(command, dt)
	if weapons.current: camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(hip_fov) * 0.5) * lerpf(1.0, weapons.current.ads_fov_factor, smoothstep(0.0, 1.0, weapons.aim_fraction))))
	command.fire_pressed = false; command.look = Vector2.ZERO
func _slide(dt: float) -> void:      # move_and_slide depends on the engine's own delta
	var motion := velocity * dt
	for i in 3:
		var k := move_and_collide(motion)
		if k == null: return
		motion = k.get_remainder().slide(k.get_normal())
func press_fire() -> void: command.fire_pressed = true; command.fire_held = true
func release_fire() -> void: command.fire_held = false; command.fire_pressed = false
