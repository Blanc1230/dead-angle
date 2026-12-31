class_name Flashlight
extends SpotLight3D
## Hand torch on the weapon side: a shadowed spot whose cookie carries hotspot and spill, with a little lag
## behind the view, plus the soft light its spot throws back from the surface it hits.
const RAY := 14.0
const BEAM := 17.0
const BOUNCE := 3.0                  ## of a white wall right in front
const FILL := 0.045
const LAG := 17.0
const MOST_TURN := deg_to_rad(9.0)
var on := false
var _p: Player
var _bounce: SpotLight3D
var _fill: OmniLight3D               ## light that has crossed the room twice; keeps hands and weapon from being a cut-out
var _aim := Basis.IDENTITY
var _wobble := Spring3.new(70.0, 9.0)
var _level := 0.0
var _off := Vector3(0.1, -0.1, -0.5)  ## lamp position seen from the eye, smoothed
var _lost := false                   ## dropped with the body: keeps shining where it lies

func setup(p: Player) -> void:
	_p = p; top_level = true; visible = false; light_energy = 0.0
	_bounce = SpotLight3D.new(); _bounce.top_level = true; _bounce.visible = false; _bounce.light_specular = 0.0
	_bounce.spot_angle = 89.0; _bounce.spot_angle_attenuation = 1.0      # exactly the cosine lobe of a matt surface
	_bounce.spot_range = 10.0; _bounce.spot_attenuation = 1.0; _bounce.light_color = light_color.lerp(Color(1, 0.94, 0.86), 0.6); add_child(_bounce)
	_fill = OmniLight3D.new(); _fill.top_level = true; _fill.visible = false; _fill.omni_range = 4.0; _fill.omni_attenuation = 0.7; _fill.light_specular = 0.25; _fill.light_color = _bounce.light_color; add_child(_fill)
	for l: Light3D in [self, _bounce, _fill]: l.light_volumetric_fog_energy = 0.0       # so close to the eye, haze would lay a grey veil over everything dark

func snap() -> void: _aim = _p.rig.global_basis; _wobble.reset()
func drop() -> void: _lost = true

func toggle() -> void:
	on = not on; AudioDirector.play_first_person(&"flashlight_on" if on else &"flashlight_off", -6.0)

func update(c: PlayerCommand, delta: float) -> void:
	if c.flashlight and _p.alive: toggle()
	_level = move_toward(_level, 1.0 if on else 0.0, delta / 0.035)
	visible = _level > 0.0; _bounce.visible = visible; _fill.visible = visible
	if not visible: _aim = _p.rig.aim_basis(); return
	var held := _hold(); _aim = _aim.orthonormalized().slerp(held.basis.orthonormalized(), 1.0 - exp(-delta * LAG))
	if not _lost: _wobble.velocity += Vector3(randfn(0, 1), randfn(0, 1), 0) * 0.35 * sqrt(delta) * (0.25 + _p.speed() * 0.3)
	var shake := _wobble.step(delta) * (0.0 if Settings.get_value(&"access/reduced_motion") else 1.0)
	var eye := _p.camera.global_position; var off := held.basis.inverse() * (held.origin - eye)
	_off = _off.lerp(off, 1.0 - exp(-delta * (30.0 if _p.alive else 4.0)))
	global_transform = Transform3D(_aim * Basis.from_euler(shake), eye + held.basis * _off)
	light_energy = BEAM * _level
	_reflect(delta)

## The torch is clamped to the weapon's light mount and turns with the barrel, but never so far that a
## reload or a sprint leaves the player looking into the dark.
func _hold() -> Transform3D:
	var aim := _p.rig.aim_basis(); var eye := _p.camera.global_position
	if _p.weapons.current == null or not _p.alive: return Transform3D(aim, eye + aim * Vector3(0.10, -0.12, -0.18))
	# Just ahead of the muzzle and offset like the real lamp: nothing of the weapon or the arms can stand in the beam.
	var m := _p.weapons.light_transform(); var bore := _p.weapons.bore_ray(); var past := (bore[0] - m.origin).dot(bore[1])
	m.origin += bore[1] * (maxf(past, 0.0) + 0.03)
	var b := m.basis.orthonormalized(); var turn := b.get_rotation_quaternion().angle_to(aim.get_rotation_quaternion())
	var q := PhysicsRayQueryParameters3D.create(eye, m.origin, Layers.SOLID); q.exclude = _p.ray_exclusions()
	var r := get_world_3d().direct_space_state.intersect_ray(q)      # a barrel poked into a wall must not light the next room
	var at: Vector3 = m.origin if r.is_empty() else eye.lerp(r.position, 0.9)
	return Transform3D(aim.slerp(b, minf(0.5, MOST_TURN / maxf(turn, 0.001))), at)

func _reflect(delta: float) -> void:
	var from := global_position; var q := PhysicsRayQueryParameters3D.create(from, from - global_basis.z * RAY, Layers.WORLD | Layers.DOOR); q.exclude = _p.ray_exclusions()
	var r := get_world_3d().direct_space_state.intersect_ray(q); var goal := 0.0
	if not r.is_empty():
		var n: Vector3 = r.normal; var far := from.distance_to(r.position); goal = BOUNCE * _level * (1.0 - smoothstep(RAY * 0.5, RAY, far))
		var up := Vector3.UP if absf(n.y) < 0.9 else Vector3.FORWARD
		_bounce.global_transform = Transform3D(Basis.looking_at(n, up), r.position + n * minf(0.12, far * 0.3))
	_fill.global_position = _p.camera.global_position + _p.rig.global_basis * Vector3(-0.25, 0.35, 0.30)
	_fill.light_energy = _bounce.light_energy * FILL
	_bounce.light_energy = lerpf(_bounce.light_energy, goal, 1.0 - exp(-delta * 14.0))
