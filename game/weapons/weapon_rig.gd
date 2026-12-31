class_name WeaponRig
extends Node3D
## First-person weapons: inventory, state machine and public API. OWNER: weapons.
## Child of the player camera. The player calls tick(command, delta) once per frame; nothing runs outside it.
enum State { EMPTY, DRAW, READY, HOLSTER, RELOAD, UTILITY }
const ARMS := "res://assets/weapons/arms/arms.tscn"
const FIRE_BUFFER := 0.16                 ## a press slightly too early still counts
# --- published
var current: WeaponData
var ammo_in_magazine := 0                 ## rounds in the magazine; `chambered` comes on top, as in Events.ammo_changed
var ammo_spare := 0
var aim_fraction := 0.0
var chambered := false
var utility_id: StringName = &""
var utility_count := 0
# --- parts
var state := State.EMPTY
var slots: Array[WeaponSlot] = [null, null]
var active := -1
var motion := WeaponMotion.new()
var fire := WeaponFire.new()
var reload := WeaponReload.new()
var utilities := WeaponUtilities.new()
var arms: ArmsRig
var debris: WeaponDebris
var host: CharacterBody3D
var _camera: Node3D
var _pending := -1
var _cooldown := 0.0
var _since_shot := 9.0
var _buffer := 0.0
var _burst := 0
var _trigger := 0.0
var _dry := false
var _eject_at := -1.0
var _pump_t := -1.0                       ## progress of a pump stroke after a shot, seconds
var _pump_done := 0
var _open := false                        ## action held open on an empty magazine
var _wants_aim := false
var _shot_this_tick := 0
var _exclude: Array[RID] = []
var _last_basis := Basis()
var _seen_camera := false
var _was_floor := true
var _fall := 0.0
var _phase := 0.0
var _edge := {}
var _hand_from := Transform3D()           ## last left palm, for inertial blending between sources
var _hand_delta := Transform3D()
var _hand_t := 1.0
var _hand_source := 0
var _right_t := 0.0; var _right_last := Transform3D()
var _work_pos := Vector3.ZERO; var _work_rot := Vector3.ZERO
var _selector_t := 1.0
var _dead := false
var _blur: MeshInstance3D
var _fill: OmniLight3D
var _room_light := 0.4
var fill_scale := 1.0                     ## tests compare with and without
var _near_focus := 1.0                    ## how much of it the options leave
var _warm := 0                             ## frames in which the blur is drawn once so its pipeline exists before it is needed
var _rng := RandomNumberGenerator.new()

func _init() -> void: physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _ready() -> void:
	_camera = get_parent() as Node3D
	if _camera is Camera3D: (_camera as Camera3D).near = minf((_camera as Camera3D).near, 0.015)     # the stock runs 16 mm below the eye while aiming
	var n := get_parent()
	while n and not n is CharacterBody3D: n = n.get_parent()
	host = n as CharacterBody3D
	utilities.rig = self
	_blur = ViewShading.near_focus(); add_child(_blur); _fill = ViewShading.fill_light(); add_child(_fill)
	_make_arms(); debris = WeaponDebris.new(); debris.name = "WeaponDebris"; debris.attach(host if host else _camera)
	Settings.changed.connect(_on_setting); _on_setting(&"", null)
	Events.player_died.connect(_on_died)

func _on_died(_info: DamageInfo) -> void: _dead = true
func _exit_tree() -> void:
	if is_instance_valid(debris): debris.queue_free()

func _make_arms() -> void:
	var node: Node3D = (load(ARMS) as PackedScene).instantiate() if ResourceLoader.exists(ARMS) else DevStandIn.arms()
	arms = node as ArmsRig
	if arms == null: push_error("Arms scene root must use weapons/arms_rig.gd"); node.free(); arms = DevStandIn.arms() as ArmsRig
	arms.name = "Arms"; add_child(arms); arms.setup()

func _on_setting(_k: StringName, _v: Variant) -> void:
	var calm: bool = Settings.get_value(&"access/reduced_motion")
	motion.motion_scale = 0.4 if calm else 1.0
	motion.shake = float(Settings.get_value(&"camera/shake")) * (0.2 if calm else 1.0)
	var raw: bool = not Settings.on_mac and Settings.get_value(&"graphics/upscaler") == "fsr2"      # FSR 2 stops smoothing whatever this pass touches
	_near_focus = 0.0 if raw or Settings.get_value(&"graphics/post") == "off" else clampf(float(Settings.get_value(&"camera/dof")) / CameraFx.NEAR_ONLY, 0.0, 1.0)
	var bob: float = Settings.get_value(&"camera/head_bob"); motion.bob_scale = bob / 0.35 * 0.795 if bob < 0.35 else lerpf(0.795, 1.25, (bob - 0.35) / 0.65)

# ------------------------------------------------------------------ public API
func equip(primary: WeaponData, secondary: WeaponData, utility: StringName, difficulty: DifficultyData) -> void:
	for s in slots:
		if s: s.view.root.queue_free()
	slots = [null, null]; reload.kind = WeaponReload.Kind.NONE; utilities.cancel(); _dead = false
	var factor := difficulty.ammo_factor if difficulty else 1.0; var list: Array[WeaponData] = [primary, secondary]
	for i in 2:
		if list[i] == null: continue
		var s := WeaponSlot.new(list[i], factor); s.view = WeaponView.build(list[i]); s.view.root.visible = false; add_child(s.view.root); slots[i] = s
	utility_id = utility; utility_count = (difficulty.utilities if difficulty else 2) if utility != &"" else 0
	Events.utility_changed.emit(utility_id, utility_count)
	_exclude.clear(); active = -1; _pending = -1; current = null; state = State.EMPTY
	if slots[0]: _bring(0)
	elif slots[1]: _bring(1)
	if arms: arms.visible = active >= 0

func is_reloading() -> bool: return state == State.RELOAD
func is_aiming() -> bool: return _wants_aim and motion.aim_t > 0.5
func add_ammo(slot: int, rounds: int) -> void:
	var s := _slot(slot)
	if s == null or rounds <= 0: return
	s.spare += rounds; ammo_dirty()
func add_utility(n := 1) -> void:
	if utility_id != &"" and n > 0: utility_count += n; Events.utility_changed.emit(utility_id, utility_count)
func fire_mode() -> int: return slots[active].mode() if active >= 0 else 0
func is_busy() -> bool: return state != State.READY
## True while the weapon needs both hands and a steady body; the player should not start or keep sprinting.
func blocks_sprint() -> bool: return bool(_edge.get(&"fire", false)) or _wants_aim or state == State.UTILITY
## Circle in which the next rounds land around the crosshair (half angle, degrees), with movement, heat and the pattern of a shell.
func spread_deg() -> float: return _cone() + (current.pellet_spread_deg * 0.65 if current and current.pellets > 1 else 0.0)
func _cone() -> float:
	if current == null: return 0.0
	var speed := Vector2(motion.move.x, motion.move.z).length()
	var hip := current.hip_spread_deg * (1.0 + 0.32 * speed) * (0.8 if motion.crouch else 1.0) * (1.0 + motion.recoil.heat * 0.7)
	return lerpf(hip, 0.035 + 0.012 * speed, smoothstep(0.35, 0.95, motion.aim))
## Where the bore points, in world space: [origin, direction]. The crosshair belongs on this line.
func bore_ray() -> Array[Vector3]:
	var x := _world(motion.pose); var o := x * slots[active].view.muzzle if active >= 0 else x; return [o.origin, -o.basis.z]
func light_transform() -> Transform3D: return _world(motion.pose * slots[active].view.light_mount) if active >= 0 else global_transform
func muzzle_blocked() -> float: return motion.wall.blocked()
func seed_with(s: int) -> void: _rng.seed = s; fire.seed_with(s + 1); motion.recoil.seed_with(s + 2)
func _slot(i: int) -> WeaponSlot: return slots[i - 1] if i >= 1 and i <= 2 else null
## The aim frame is this node, not the camera: with the body camera profile the picture trails behind the aim.
func _world(x: Transform3D) -> Transform3D: return global_transform * x

func ammo_dirty() -> void:
	var s := slots[active] if active >= 0 else null
	ammo_in_magazine = s.magazine if s else 0; ammo_spare = s.spare if s else 0; chambered = s.chambered if s else false
	if s and not reload.active(): s.view.show_part(&"Round", s.magazine > 0)
	Events.ammo_changed.emit(ammo_in_magazine, ammo_spare, chambered)

# ------------------------------------------------------------------ frame
func tick(cmd: PlayerCommand, delta: float) -> void:
	if delta <= 0.0 or _camera == null or active < 0: return
	delta = minf(delta, 0.1); _shot_this_tick = 0
	_read_host(cmd, delta); _requests(cmd); _timers(delta)
	if blocks_sprint(): cmd.sprint = false             # the legs read the same command afterwards, so firing ends the run
	_simulate(cmd, delta)
	_present(delta)
	var kick := motion.recoil.take_view_kick(delta, Vector2(-cmd.look.x, cmd.look.y))
	if host and host.has_method(&"add_view_kick") and kick != Vector2.ZERO: host.call(&"add_view_kick", kick.y, kick.x)

func _pressed(key: StringName, now: bool) -> bool:
	var was: bool = _edge.get(key, false); _edge[key] = now; return now and not was

func _read_host(cmd: PlayerCommand, dt: float) -> void:
	var b := global_basis.orthonormalized()
	if _seen_camera:
		var f := -b.z; var g := -_last_basis.z
		var yaw := wrapf(atan2(-f.x, -f.z) - atan2(-g.x, -g.z), -PI, PI) if absf(f.y) < 0.995 else 0.0
		var pitch := asin(clampf(f.y, -1, 1)) - asin(clampf(g.y, -1, 1))
		motion.camera_rate = Vector2(yaw * cos(asin(clampf(f.y, -1, 1))), pitch) / dt if absf(yaw) + absf(pitch) < 1.2 else Vector2.ZERO
	_last_basis = b; _seen_camera = true
	var v := host.velocity if host else Vector3.ZERO
	var fy := atan2(b.z.x, b.z.z); motion.move = Basis(Vector3.UP, -fy) * Vector3(v.x, 0, v.z)
	var speed := Vector2(v.x, v.z).length(); var stands: Variant = host.get(&"grounded") if host else true; var floor_now: bool = stands if stands != null else host.is_on_floor()
	if not floor_now: _fall = maxf(_fall, -v.y)
	elif not _was_floor: motion.land(_fall); _fall = 0.0
	_was_floor = floor_now
	motion.crouch = host != null and host.get(&"stance") == &"crouch"
	var l: Variant = host.get(&"lean") if host else null; motion.lean = float(l) if l != null else 0.0
	var phase: Variant = host.get(&"step_phase") if host else null
	if phase != null: motion.step_phase = float(phase) * PI          # the player counts footfalls
	else: _phase = fmod(_phase + speed * dt * PI / lerpf(0.62, 1.05, clampf(speed / 5.0, 0.0, 1.0)), TAU * 64.0); motion.step_phase = _phase
	var fast: Variant = host.call(&"is_sprinting") if host and host.has_method(&"is_sprinting") else (cmd.sprint and speed > 2.6)
	motion.sprinting = bool(fast) and not cmd.fire_held and _burst == 0 and state != State.RELOAD and state != State.UTILITY and not cmd.aim and motion.wall.angle < 0.6
	var aims := cmd.aim and state == State.READY and not _dead and motion.sprint_weight() < 0.5 and _sight_fits()
	if aims != _wants_aim: _wants_aim = aims; AudioDirector.rustle(false)
	motion.lowered = _dry and state == State.READY
	motion.aside = host != null and host.has_method(&"is_vaulting") and host.call(&"is_vaulting")

## Aiming brings the weapon closer to the body than the hip, so it can fit where the hip pose does not.
func _sight_fits() -> bool:
	var reach := -(motion.aimed_pose() * slots[active].view.muzzle.origin).z; return motion.wall.limit > reach + (-0.05 if _wants_aim else 0.03)

func _requests(cmd: PlayerCommand) -> void:
	if _pressed(&"fire", cmd.fire_held or cmd.fire_pressed) or cmd.fire_pressed: _on_trigger()
	if _dead:
		if state != State.HOLSTER and state != State.EMPTY: _interrupt(); state = State.HOLSTER; _pending = -1
		return
	if _pressed(&"slot1", cmd.slot == 1): _select(0)
	if _pressed(&"slot2", cmd.slot == 2): _select(1)
	if _pressed(&"mode", cmd.fire_mode) and state == State.READY: _cycle_mode()
	if _pressed(&"reload", cmd.reload): _try_reload()
	if _pressed(&"utility", cmd.utility): _try_utility()

func _on_trigger() -> void:
	var s := slots[active]
	if state == State.RELOAD and reload.kind == WeaponReload.Kind.SHELLS:
		_buffer = 2.4; reload.stop_after_shell = true
		if reload.may_fire(): _end_reload()
		return
	if state == State.RELOAD and reload.may_fire(): _end_reload()
	if state != State.READY and state != State.DRAW: return
	_buffer = FIRE_BUFFER
	if state == State.READY and not s.chambered and not s.needs_cycle and motion.wall.blocked() < 0.5:
		_buffer = 0.0; _trigger = 1.0
		if s.mag_in and s.magazine > 0: _start_reload(WeaponReload.Kind.CYCLE); return
		sound(&"dry_fire"); _dry = true

func _select(i: int) -> void:
	if slots[i] == null: return
	if i == active and state != State.HOLSTER: return
	if state == State.UTILITY and not utilities.may_cancel(): return
	_interrupt(); _pending = i
	if state != State.HOLSTER: state = State.HOLSTER; sound(&"holster")
	if i == active: _pending = -1; state = State.DRAW       # changed mind half way down
func _interrupt() -> void:
	if reload.active(): reload.abort()
	utilities.cancel(); _burst = 0; _buffer = 0.0

func _cycle_mode() -> void:
	var s := slots[active]
	if s.data.modes.size() < 2: return
	s.mode_index = (s.mode_index + 1) % s.data.modes.size(); _burst = 0; _buffer = 0.0; _selector_t = 0.0
	sound(&"selector"); motion.bump(Vector3(0, 0.0008, 0), Vector3(0.2, 0.25, 1.1)); Events.fire_mode_changed.emit(s.mode())

func _try_reload() -> void:
	var s := slots[active]
	if state != State.READY or _pump_t >= 0.0: return
	if s.needs_cycle: _start_reload(WeaponReload.Kind.CYCLE); return
	if not s.can_reload():
		motion.bump(Vector3(0, 0.004, 0), Vector3(1.2, 1.0, -3.0)); sound(&"mag_check"); return      # a look at the magazine: full, or nothing left
	if s.data.per_shell_reload: _start_reload(WeaponReload.Kind.SHELLS)
	else: _start_reload(WeaponReload.Kind.PARTIAL if s.chambered else WeaponReload.Kind.EMPTY)
func _start_reload(k: WeaponReload.Kind) -> void:
	_burst = 0; _dry = false; state = State.RELOAD; reload.begin(self, slots[active], k)
func _end_reload() -> void:
	if reload.active(): reload.abort()
	state = State.READY

func _try_utility() -> void:
	if state != State.READY or _pump_t >= 0.0 or utility_id == &"": return
	if utility_count <= 0: sound(&"empty_pouch"); motion.bump(Vector3(-0.002, -0.003, 0), Vector3(-0.6, 0.8, 1.0)); return
	if utilities.begin(utility_id): state = State.UTILITY; _burst = 0; _buffer = 0.0
func utility_spent() -> void:
	utility_count = maxi(utility_count - 1, 0); Events.utility_changed.emit(utility_id, utility_count)

func _bring(i: int) -> void:
	for k in 2:
		if slots[k]: slots[k].view.root.visible = k == i
	active = i; _pending = -1; _warm = 3; var s := slots[i]; current = s.data; motion.bind(s.view); motion.stow = 1.0; state = State.DRAW
	_cooldown = 0.0; _since_shot = 9.0; _eject_at = -1.0; _pump_t = -1.0; _dry = false; _buffer = 0.0; _burst = 0
	_open = not s.chambered and not s.data.per_shell_reload and s.magazine == 0
	s.view.set_bolt(1.0 if _open else 0.0); s.view.set_pump(0.0); s.view.show_part(&"Magazine", s.mag_in); s.view.show_part(&"Round", s.magazine > 0); s.view.show_part(&"Shell", false)
	if arms: arms.stance(s.view.has(&"Slide")); arms.set_pose(arms.right, s.view.pose_r, 99.0); arms.set_pose(arms.left, s.view.pose_l, 99.0)
	_hand_t = 1.0; _hand_source = 0; _selector_t = 1.0; _turn_selector(1.0)
	sound(&"draw"); Events.weapon_changed.emit(current); ammo_dirty(); Events.fire_mode_changed.emit(s.mode())

func _timers(dt: float) -> void:
	if not (_edge.get(&"fire", false) and (motion.sprint_weight() > 0.05 or state == State.DRAW)): _buffer = maxf(_buffer - dt, 0.0)
	match state:
		State.HOLSTER:
			motion.stow = minf(motion.stow + dt / current.holster_time, 1.0)
			if motion.stow >= 1.0:
				if _dead: state = State.EMPTY; slots[active].view.root.visible = false; arms.visible = false
				elif _pending >= 0: _bring(_pending)
		State.DRAW:
			motion.stow = maxf(motion.stow - dt / current.draw_time, 0.0)
			if motion.stow <= 0.0:
				state = State.READY; motion.bump(Vector3(0, 0.003, -0.002), Vector3(0.9, -0.5, 0.8)); _resume()
		State.RELOAD: pass
		State.UTILITY:
			if not utilities.step(dt): state = State.READY
	if _selector_t < 1.0: _selector_t = minf(_selector_t + dt / 0.11, 1.0); _turn_selector(_selector_t)
## Finishes whatever a weapon change interrupted.
func _resume() -> void:
	var s := slots[active]
	if s.needs_cycle: _start_reload(WeaponReload.Kind.CYCLE)
	elif not s.mag_in and s.spare > 0: _start_reload(WeaponReload.Kind.PARTIAL if s.chambered else WeaponReload.Kind.EMPTY)
	elif not s.chambered and s.magazine > 0: _start_reload(WeaponReload.Kind.CYCLE)

func _turn_selector(u: float) -> void:
	var s := slots[active]; var n := s.data.modes.size(); var step := deg_to_rad(38.0)
	var to := s.mode_index * step; var from := posmod(s.mode_index - 1, maxi(n, 1)) * step
	s.view.set_selector(lerpf(from, to, smoothstep(0.0, 1.0, u)))

# ------------------------------------------------------------------ firing. Shots land on their exact time inside the frame.
func _can_shoot() -> bool:
	return state == State.READY and not _dead and slots[active].chambered and _pump_t < 0.0 and motion.away < 0.2 and motion.sprint_weight() < 0.22 and motion.wall.blocked() < 0.5
func _wants_shot() -> bool:
	match slots[active].mode():
		WeaponData.Mode.AUTO: return _edge.get(&"fire", false) or _buffer > 0.0
		WeaponData.Mode.BURST: return _burst > 0 or _buffer > 0.0
	return _buffer > 0.0

func _simulate(_cmd: PlayerCommand, delta: float) -> void:
	motion.step(delta, _wants_aim); aim_fraction = motion.aim
	var left := delta
	while _can_shoot() and _wants_shot() and _cooldown <= left and _shot_this_tick < 8:
		var wait := maxf(_cooldown, 0.0); _advance(wait); left -= wait; _shoot()
	_advance(left)
	var want := 1.0 if _edge.get(&"fire", false) and state == State.READY else 0.0
	_trigger = move_toward(_trigger, want, delta * (28.0 if want > _trigger else 16.0))

func _advance(dt: float) -> void:
	if dt <= 0.0: return
	_cooldown = maxf(_cooldown - dt, 0.0); _since_shot += dt; motion.recoil.step(dt)
	if _eject_at >= 0.0:
		_eject_at -= dt
		if _eject_at < 0.0: _eject(-_eject_at)
	if _pump_t >= 0.0: _step_pump(dt)
	if reload.active():
		reload.step(dt)
		if not reload.active() and state == State.RELOAD: state = State.READY

func _shoot() -> void:
	var s := slots[active]; var d := s.data; _shot_this_tick += 1
	var speed := Vector2(motion.move.x, motion.move.z).length()
	var control := (1.0 + 0.16 * minf(speed, 4.0)) * (1.0 + 0.55 * motion.recoil.heat) * (0.78 if motion.crouch else 1.0) * lerpf(1.0, 0.92, motion.aim)
	# the round leaves before the weapon moves
	var pose := motion.compose(); var x := _world(pose); var muzzle := x * s.view.muzzle
	_refresh_exclude(); var target := _aim_point(x, muzzle, s)
	var origin := x * Vector3(s.view.muzzle.origin.x, s.view.muzzle.origin.y, minf(s.view.muzzle.origin.z + 0.12, 0.0))
	var dir := (target - origin).normalized(); var space := get_world_3d().direct_space_state
	# somebody pressed against the muzzle, or a target nearer than it: the round starts at the eye instead of behind him
	if fire.body_between(space, global_position, origin, _exclude) or fire.wall_between(space, global_position, origin, _exclude) or (target - origin).dot(-muzzle.basis.z) < 0.05: origin = global_position; dir = (muzzle.origin - origin).normalized() if motion.aim < 0.5 else -(x * s.view.sight).basis.z
	var spread := _cone(); s.consume(); _dry = false
	fire.shoot(space, d, origin, dir, spread, host, _exclude)
	Fx.muzzle(muzzle, d.suppressed, true); AudioDirector.shot(d, muzzle.origin, true)
	Events.noise.emit(muzzle.origin, d.loudness_m, &"shot", host); Events.weapon_fired.emit(d, host)
	motion.recoil.fire(control, motion.shake, motion.aim, 0.0 if s.mode() == WeaponData.Mode.PUMP else _open_time(d))
	_since_shot = 0.0; _trigger = 1.0; _open = false
	_cooldown = 60.0 / d.rounds_per_minute
	match s.mode():
		WeaponData.Mode.PUMP: _pump_t = 0.0; _pump_done = 0; _buffer = 0.0
		WeaponData.Mode.BURST:
			_burst = (_burst if _burst > 0 else 3) - 1; _buffer = 0.0
			if _burst == 0: _cooldown += 0.075
			if not s.chambered: _burst = 0
		_: _buffer = 0.0
	if s.mode() != WeaponData.Mode.PUMP:
		_eject_at = _open_time(d) * 0.8
		if not s.chambered: _open = true
	ammo_dirty()

## At the eye the round goes exactly to the point the sight covers. At the hip it goes to the crosshair, pulled towards the
## bore by a share of what sway and recoil do to it: the muzzle may jump further than the shots do.
const HIP_PULL := 0.40
func _aim_point(x: Transform3D, muzzle: Transform3D, s: WeaponSlot) -> Vector3:
	var space := get_world_3d().direct_space_state; var a := smoothstep(0.45, 0.95, motion.aim); var far := clampf(motion.focus, 2.4, 25.0)
	var cross := global_position - global_basis.z.normalized() * far; var bore := cross.lerp(muzzle.origin - muzzle.basis.z * muzzle.origin.distance_to(cross), HIP_PULL)
	if a <= 0.0: return bore
	var line := x * s.view.sight; var seen := fire.sight_point(space, line.origin, -line.basis.z, _exclude)
	if a >= 1.0: return seen
	return bore.lerp(line.origin - line.basis.z * line.origin.distance_to(bore), a)

func _refresh_exclude() -> void:
	if not _exclude.is_empty() or host == null: return
	if host.has_method(&"ray_exclusions"): _exclude.assign(host.call(&"ray_exclusions")); return
	_exclude.append(host.get_rid())
	for c: CollisionObject3D in host.find_children("*", "CollisionObject3D", true, false): _exclude.append(c.get_rid())

static func _open_time(d: WeaponData) -> float: return minf(60.0 / d.rounds_per_minute * 0.34, 0.030)
func _eject(late: float) -> void:
	var s := slots[active]; var e := _world(motion.pose * s.view.eject); var v := host.velocity if host else Vector3.ZERO
	var out := e.basis.x * _rng.randf_range(2.0, 2.9) + e.basis.y * _rng.randf_range(0.5, 1.2) + e.basis.z * _rng.randf_range(-1.7, -0.5)
	var kind: StringName = &"shell" if s.view.has(&"Pump") else (&"pistol" if s.data.class_key in [&"WCLASS_PISTOL", &"WCLASS_SMG"] else &"rifle")
	Fx.casing(Transform3D(e.basis, e.origin + out * late), out * (0.62 if kind == &"shell" else 1.0) + v, kind)

func _step_pump(dt: float) -> void:
	var cyc := 60.0 / slots[active].data.rounds_per_minute; _pump_t += dt
	if _pump_done == 0 and _pump_t >= cyc * 0.24: _pump_done = 1; pump_stroke(true)
	if _pump_done == 1 and _pump_t >= cyc * 0.58: _pump_done = 2; pump_stroke(false)
	if _pump_t >= cyc * 0.80: _pump_t = -1.0
var _stroke := 0; var _stroke_t := 9.0
## Rearward and forward stroke of the pump: the only place where a shotgun changes its chamber.
func pump_stroke(back: bool) -> void:
	_stroke = 1 if back else 2; _stroke_t = 0.0; var s := slots[active]
	if back:
		sound(&"pump_back"); motion.bump(Vector3(0, -0.004, 0.011), Vector3(1.5, -0.7, -1.4))
		if s.needs_cycle: _eject(0.0)
	else: s.feed(); sound(&"pump_forward"); motion.bump(Vector3(0, 0.002, -0.012), Vector3(-1.7, 0.4, 0.9)); ammo_dirty()
func close_action() -> void: _open = false; _since_shot = minf(_since_shot, 0.0) + _open_time(current)

func _mechanics(dt: float) -> void:
	var s := slots[active]; var v := s.view
	if v.has(&"Pump"):
		_stroke_t += dt; var u := smoothstep(0.0, 1.0, clampf(_stroke_t / 0.15, 0.0, 1.0))
		var p := u if _stroke == 1 else (1.0 - u if _stroke == 2 else 0.0)
		v.set_pump(p); v.set_bolt(clampf(p * 1.15 - 0.05, 0.0, 1.0))
	else:
		var a := _open_time(s.data); var b := a * 1.35; var f := 0.0
		if _since_shot < a: f = sin(PI * 0.5 * _since_shot / a)
		elif _open: f = 1.0
		elif _since_shot < a + b: f = 1.0 - pow((_since_shot - a) / b, 1.6)
		if _open and _since_shot >= a: f = 1.0
		if reload.active() and reload.charge > 0.0 and not _open: f = maxf(f, reload.charge)
		v.set_bolt(f); v.set_charging(reload.charge if reload.active() else 0.0)
	v.set_trigger(_trigger)
	if arms: arms.set_trigger(_trigger)

# ------------------------------------------------------------------ presentation
func _present(dt: float) -> void:
	var s := slots[active]; var space := get_world_3d().direct_space_state
	_mechanics(dt)
	var tp := Vector3.ZERO; var tr := Vector3.ZERO
	if state == State.RELOAD and reload.active(): reload.present(motion.pose); tp = reload.work_pos; tr = reload.work_rot
	elif state == State.UTILITY: tp = utilities.work_pos; tr = utilities.work_rot
	var k := 1.0 - exp(-dt * 24.0); _work_pos = _work_pos.lerp(tp, k); _work_rot = _work_rot.lerp(tr, k); motion.work_pos = _work_pos; motion.work_rot = _work_rot
	_refresh_exclude(); _focus(space, dt)
	motion.wall.probe(space, global_transform, s.view, host.velocity if host else Vector3.ZERO, motion.camera_rate.x, _exclude, dt)
	var pose := motion.compose(); s.view.root.transform = pose
	var soft := smoothstep(0.55, 1.0, motion.aim) * _near_focus; _warm = maxi(_warm - 1, 0); _blur.visible = soft > 0.01 or _warm > 0
	if _blur.visible: (_blur.material_override as ShaderMaterial).set_shader_parameter(&"strength", soft)
	if arms == null: return
	var source := 0; var palm := pose * s.view.left_grip(); var finger := s.view.pose_l
	if reload.active(): reload.present(pose); source = 1; palm = reload.hand; finger = reload.finger_pose
	elif state == State.UTILITY and utilities.uses_hand(): source = 2; palm = utilities.hand; finger = utilities.finger_pose
	if source != _hand_source: _hand_source = source; _hand_t = 0.0; _hand_delta = palm.affine_inverse() * _hand_from
	if _hand_t < 1.0:           # the difference at the switch fades out, so no source change is ever visible as a jump
		_hand_t = minf(_hand_t + dt / 0.24, 1.0); var u := 1.0 - _hand_t; u = u * u * (3.0 - 2.0 * u)
		palm = palm * Transform3D(Basis(Quaternion.IDENTITY.slerp(_hand_delta.basis.get_rotation_quaternion(), u)), _hand_delta.origin * u)
	_hand_from = palm
	var right := pose * s.view.grip_r; var apart := state == State.UTILITY and utilities.right_busy
	_right_t = move_toward(_right_t, 1.0 if apart else 0.0, dt / 0.14)       # leaving and taking the grip again
	if apart: _right_last = utilities.hand_r
	if _right_t > 0.0: right = WeaponUtilities.mix_palm(right, _right_last, _right_t)
	arms.set_pose(arms.left, finger, 9.0); arms.set_pose(arms.right, utilities.pose_r if apart else s.view.pose_r, 9.0)
	arms.left.pole = arms.left.hang.lerp(Vector3(-1.0, 0.05, -0.25), utilities.elbow_out)
	arms.left.drop = lerpf(arms.left.drop, 0.45 if source == 2 and utility_id != &"dressing" else 0.0, 1.0 - exp(-dt * 12.0))
	arms.solve(right, palm, dt)

var _focus_wait := 0.0; var _focus_goal := 9.0
func _focus(space: PhysicsDirectSpaceState3D, dt: float) -> void:
	_focus_wait -= dt
	if _focus_wait <= 0.0:
		_focus_wait = 0.05; _room_light = Game.map.light_level(global_position) if Game.map else 0.5; var c := global_transform; _focus_goal = fire.sight_point(space, c.origin, -c.basis.z, _exclude).distance_to(c.origin)
	# behind raised sights the light from the face falls on their flat rear, a hand's width away, so most of it goes
	_fill.light_energy = lerpf(_fill.light_energy, lerpf(0.028, 0.17, _room_light) * lerpf(1.0, lerpf(0.5, 0.30, _room_light), motion.aim) * fill_scale, 1.0 - exp(-dt * (4.0 + 8.0 * motion.aim)))
	motion.focus = lerpf(motion.focus, clampf(_focus_goal, 2.4, 25.0), 1.0 - exp(-dt * 7.0))

func drop_magazine(loaded: bool) -> void:
	var s := slots[active]
	if s.view.has(&"Magazine"):
		var x := _world(motion.pose); var v := host.velocity if host else Vector3.ZERO
		debris.drop(s.data.id, s.view.part[&"Magazine"], x * (s.view.home[&"Magazine"] as Transform3D), v - x.basis * s.view.mag_well.basis.y * 0.55, loaded)
## Handling sounds are heard first person; the loud ones also reach the ears of the AI.
func sound(id: StringName) -> void:
	WeaponSounds.play(id, current, global_position, host)
