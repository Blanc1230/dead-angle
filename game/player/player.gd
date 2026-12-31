class_name Player
extends CharacterBody3D
## The person behind the camera: state, health and the published API. Movement lives in PlayerMotor,
## view motion in CameraRig, the photographic image in CameraFx. This script only orders the work, so
## that one frame always runs input, look, camera, weapon, interaction in that sequence.
const PITCH_LIMIT := deg_to_rad(86.0)
const RECOVERY_DELAY := 6.0          ## seconds without a hit before the body steadies itself
const RECOVERY_RATE := 3.5           ## health per second
const LOW_HEALTH := 38.0
const SAFE_FALL := 7.6               ## landing speed in m/s that legs still absorb, about 2.9 m
const CRY_PAUSE := 0.3               ## seconds: the rounds of one burst are one cry

var health := 100.0
var max_health := 100.0
var alive := true
var frozen := false
var command := PlayerCommand.new()
var controller: Object               ## anything with poll(delta) -> PlayerCommand, optionally refresh_move(command)
var yaw := 0.0                       ## radians, includes real recoil
var pitch := 0.0
var look_rate := Vector2.ZERO        ## rad/s of deliberate looking, x yaw right, y pitch up
var weapons: WeaponRig

var stance: StringName:
	get: return &"crouch" if motor.crouch > 0.5 else &"stand"
var lean: float:
	get: return motor.lean
var crouch_fraction: float:
	get: return motor.crouch
var sprint_fraction: float:
	get: return motor.sprint
var grounded: bool:
	get: return motor.grounded
var step_phase: float:               ## rises by 1 per footfall; even values are the left foot
	get: return steps.phase

@onready var motor: PlayerMotor = $Motor
@onready var steps: PlayerSteps = $Steps
@onready var rig: CameraRig = $CameraRig
@onready var camera: Camera3D = $CameraRig/Camera
@onready var fx: CameraFx = $CameraFx
@onready var interaction: PlayerInteraction = $Interaction
@onready var flashlight: Flashlight = $CameraRig/Flashlight

var _idle := PlayerCommand.new()
var _since_hit := INF
var _ceiling := 100.0                ## health that natural recovery may reach
var _room: RoomVolume
var _room_seen := false
var _state := {}
var _breath := 0.0
var _cry := false                    ## pain to be voiced with the next tick: one cry for all pellets of a shell, none for whoever has died of it
var _zone_height := 0.0

func _ready() -> void:
	collision_layer = Layers.PLAYER; collision_mask = Layers.SOLID | Layers.ENEMY
	for h: Hitbox in $Hitboxes.get_children(): h.owner_body = self
	controller = $Input
	weapons = _make_weapons(); weapons.name = "WeaponRig"; camera.add_child(weapons)
	yaw = global_rotation.y; global_rotation = Vector3(0, yaw, 0)
	motor.setup(self); steps.setup(self); rig.setup(self); interaction.setup(self); flashlight.setup(self); fx.bind(camera, self)
	camera.make_current(); rig.snap()
	Events.player_spawned.emit.call_deferred(self)

func _make_weapons() -> WeaponRig:
	const SCENE := "res://weapons/weapon_rig.tscn"
	return (load(SCENE) as PackedScene).instantiate() if ResourceLoader.exists(SCENE) else WeaponRig.new()

# ---------------------------------------------------------------- one frame
func _process(delta: float) -> void:
	command = _idle
	if alive and not frozen and controller:
		var c: PlayerCommand = controller.call(&"poll", delta)
		if c: command = c
	_look(command.look, delta)
	motor.latch(command)
	rig.update(delta)
	weapons.tick(_weapon_command(), delta)
	interaction.update(command, delta)
	flashlight.update(command, delta)
	fx.update(delta)

func _physics_process(delta: float) -> void:
	rotation.y = yaw
	# Physics runs before _process inside a frame. Reading the legs again here saves one frame of delay.
	if alive and not frozen and command != _idle and controller and controller.has_method(&"refresh_move"): controller.call(&"refresh_move", command)
	motor.tick(delta)
	_place_hitboxes()
	if alive:
		if _cry: AudioDirector.play_first_person(&"player_hit")
		_recover(delta); _breathe(delta)
	_cry = false
	_watch_room(); _publish_state()

func _look(look: Vector2, delta: float) -> void:
	look_rate = look / maxf(delta, 0.0001)
	if look == Vector2.ZERO: return
	yaw = wrapf(yaw - look.x, -PI, PI); pitch = clampf(pitch + look.y, -PITCH_LIMIT, PITCH_LIMIT)
	rig.countered(look)

## Both hands are on the obstacle during a vault, so the weapon only idles.
func _weapon_command() -> PlayerCommand:
	return _idle if motor.vaulting or not alive else command

# ---------------------------------------------------------------- published API
func eye_position() -> Vector3: return camera.global_position
## Where bullets go. Equal to the camera direction except in the body camera, which trails the weapon.
func aim_direction() -> Vector3: return rig.aim_basis() * Vector3.FORWARD
func speed() -> float: return Vector2(velocity.x, velocity.z).length()
func is_light_on() -> bool: return flashlight.on
func is_vaulting() -> bool: return motor.vaulting
func is_sprinting() -> bool: return motor.sprint > 0.3
## Where the crosshair belongs on screen. Differs from the centre only with the body camera profile.
func aim_screen_position() -> Vector2: return fx.lens_point(camera.unproject_position(camera.global_position + aim_direction() * 50.0))
## Bodies and body zones that this player's own rays must ignore.
func ray_exclusions() -> Array[RID]:
	var out: Array[RID] = [get_rid()]
	for h: Hitbox in $Hitboxes.get_children(): out.append(h.get_rid())
	return out

## 0 invisible .. 1 fully lit and moving: what an observer can make out, before distance.
func exposure() -> float:
	var light: float = Game.map.light_level(global_position + Vector3.UP) if Game.map else 0.5
	var e := light * lerpf(1.0, 0.78, motor.crouch) * (1.0 + 0.18 * clampf(speed() / PlayerMotor.SPRINT, 0.0, 1.0))
	if flashlight.on: e = maxf(e + 0.25, 0.85)
	return clampf(e, 0.0, 1.0)

func teleport(xf: Transform3D) -> void:
	yaw = xf.basis.get_euler().y; pitch = 0.0; velocity = Vector3.ZERO
	global_transform = Transform3D(Basis(Vector3.UP, yaw), xf.origin)
	motor.reset(); steps.reset(); reset_physics_interpolation(); rig.snap(); flashlight.snap()

func set_look(new_yaw: float, new_pitch: float) -> void:
	yaw = wrapf(new_yaw, -PI, PI); pitch = clampf(new_pitch, -PITCH_LIMIT, PITCH_LIMIT); rig.snap_view()

## Positive pitch is up, positive yaw is left. `recovery` 0..1 is the share that settles back by itself.
func add_view_kick(pitch_rad: float, yaw_rad: float, recovery := 0.0) -> void:
	if alive: rig.add_view_kick(pitch_rad, yaw_rad, recovery)

func freeze(on: bool) -> void:
	frozen = on
	if on: command = _idle; interaction.release()

# ---------------------------------------------------------------- health
func take_damage(info: DamageInfo) -> void:
	if not alive or info.amount <= 0.0: return
	var d := _difficulty()
	if d and info.source != self and info.source != null: info.amount *= d.damage_to_player
	_cry = _cry or _since_hit > CRY_PAUSE
	_ceiling = maxf(_ceiling, health); health = maxf(health - info.amount, 0.0); _since_hit = 0.0      # what a dressing gave back may recover again
	_ceiling = minf(_ceiling, health + (max_health - health) * (d.recovery if d else 0.4))
	rig.flinch(info); fx.hit(info.amount)
	Events.player_damaged.emit(info, health)
	if health <= 0.0: _die(info)

func fall_damage(landing_speed: float) -> void:
	if landing_speed <= SAFE_FALL: return
	var i := DamageInfo.new(); i.amount = (landing_speed - SAFE_FALL) * 16.0; i.zone = &"leg"; i.position = global_position; i.direction = Vector3.UP
	take_damage(i)

func _die(info: DamageInfo) -> void:
	alive = false; command = _idle; interaction.release(); flashlight.drop()
	collision_layer = 0
	for h: Hitbox in $Hitboxes.get_children(): h.set_deferred(&"monitorable", false); h.collision_layer = 0
	rig.fall(info); fx.die()
	AudioDirector.play_first_person(&"player_death")
	Events.player_died.emit(info)

func _recover(delta: float) -> void:
	_since_hit += delta
	if _since_hit > RECOVERY_DELAY and health < _ceiling: health = minf(health + RECOVERY_RATE * delta, _ceiling)

## Heavy breathing while badly hurt or after a long sprint. The interval follows the camera's own breathing.
func _breathe(delta: float) -> void:
	var need := maxf(clampf((LOW_HEALTH - health) / LOW_HEALTH, 0.0, 1.0), rig.exertion - 0.45)
	if need <= 0.02: _breath = minf(_breath + delta, 0.0) if _breath < 0.0 else 0.4; return
	_breath -= delta
	if _breath > 0.0: return
	_breath = 1.0 / rig.breath_rate()
	AudioDirector.play_first_person(&"player_breath", lerpf(-14.0, -2.0, clampf(need, 0.0, 1.0)))
	if health < LOW_HEALTH and not _state.get("breathing", false): _state["breathing"] = true; Events.subtitle.emit(&"SUB_PLAYER_BREATH", 2.0)
	elif health >= LOW_HEALTH: _state["breathing"] = false

func _difficulty() -> DifficultyData: return Game.config.difficulty if Game.config else null

# ---------------------------------------------------------------- derived state
## The zones follow the real pose, so leaning out exposes the head and one shoulder and nothing else.
func _place_hitboxes() -> void:
	var side := motor.lean_offset(); var h := motor.height()
	($Hitboxes/Head as Node3D).position = Vector3(side, h - 0.14, 0)
	var torso: Node3D = $Hitboxes/Torso
	torso.position = Vector3(side * 0.62, h * 0.665, 0); torso.rotation.z = -side * 0.9
	($Hitboxes/Legs as Node3D).position = Vector3(0, h * 0.24, 0)
	if absf(h - _zone_height) > 0.02:     # physics shapes must not be scaled, so they are resized
		_zone_height = h
		(($Hitboxes/Torso/Shape as CollisionShape3D).shape as CapsuleShape3D).height = h * 0.4
		(($Hitboxes/Legs/Shape as CollisionShape3D).shape as CapsuleShape3D).height = h * 0.48

func _watch_room() -> void:
	if Game.map == null: return
	var r: RoomVolume = Game.map.room_at(global_position + Vector3.UP)
	if r == _room and _room_seen: return
	if r == null and _room_seen: return      # inside a doorway: still belongs to the last room
	_room = r; _room_seen = true
	Events.player_room_changed.emit(r.room_id if r else &""); AudioDirector.set_listener_room(r)

func _publish_state() -> void:
	var s := {stance = stance, lean = signf(snappedf(motor.lean, 0.34)), sprint = motor.sprint > 0.5, light = flashlight.on, health = ceilf(health)}
	for k: String in s:
		if _state.get(k) != s[k]: _state.merge(s, true); Events.player_state.emit(s); return
