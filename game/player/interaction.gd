class_name PlayerInteraction
extends Node
## Finds what the player looks at, shows its prompt and runs taps, holds and careful door handling.
const REACH := 2.1
const ASSIST := 0.09                 ## radius of the second, forgiving cast for small things
const NOTCH := 0.07                  ## share of a full swing per wheel notch

var focus: Interactable
var _p: Player
var _prompt: StringName = &""
var _held := 0.0
var _armed := false                  ## the press began on this focus
var _progress := 0.0
var _leaf: Door
var _wheel_goal := 0.0
var _wheel_at := -9999
var _ray := PhysicsRayQueryParameters3D.new()
var _wide := PhysicsShapeQueryParameters3D.new()
var _ball := SphereShape3D.new()

func setup(p: Player) -> void:
	_p = p; _ray.collide_with_areas = true; _ray.collision_mask = Layers.INTERACT
	_ball.radius = ASSIST; _wide.shape = _ball; _wide.collide_with_areas = true; _wide.collide_with_bodies = false; _wide.collision_mask = Layers.INTERACT

func release() -> void: _set_focus(null)

func update(c: PlayerCommand, delta: float) -> void:
	if not _p.alive or _p.frozen or _p.motor.vaulting: release(); return
	_set_focus(_look())
	var notches: Variant = _p.controller.get(&"wheel")
	if notches is float and notches != 0.0 and not c.interact_held: _nudge_door(notches)
	if focus == null: _set_progress(0.0); _armed = false; return
	if c.interact_pressed: _armed = true; _held = 0.0
	if not _armed: return
	if focus.hold_seconds > 0.0:
		if not c.interact_held: _armed = false; _set_progress(0.0); return
		_held += delta; _set_progress(clampf(_held / focus.hold_seconds, 0.0, 1.0))
		if _held >= focus.hold_seconds: _armed = false; _set_progress(0.0); focus.interact(_p)
		return
	_armed = false; focus.interact(_p)

# ---------------------------------------------------------------- looking
func _look() -> Interactable:
	var eye := _p.camera.global_position; var dir := _p.aim_direction(); var space := _p.get_world_3d().direct_space_state
	_ray.from = eye; _ray.to = eye + dir * REACH
	var r := space.intersect_ray(_ray); var it := _usable(r.get("collider")) if not r.is_empty() else null
	if it: return it if _visible(space, eye, r.position, it) else null
	_wide.transform = Transform3D(Basis.IDENTITY, eye + dir * 0.25); _wide.motion = dir * (REACH - 0.25)
	var f := space.cast_motion(_wide)
	if f[1] >= 1.0: return null
	_wide.transform.origin += _wide.motion * f[1]; _wide.motion = Vector3.ZERO
	for s in space.intersect_shape(_wide, 4):
		it = _usable(s.collider)
		if it and _visible(space, eye, _wide.transform.origin, it): return it
	return null

func _usable(o: Object) -> Interactable:
	var it := o as Interactable
	return it if it and it.can_interact(_p) else null

## A wall in between hides an object; its own body does not.
func _visible(space: PhysicsDirectSpaceState3D, eye: Vector3, at: Vector3, it: Interactable) -> bool:
	var q := PhysicsRayQueryParameters3D.create(eye, at, Layers.SOLID, [_p.get_rid()]); var r := space.intersect_ray(q)
	if r.is_empty(): return true
	var whole := it.get_parent(); var c := r.collider as Node
	if c == whole or c.is_ancestor_of(it) or it.is_ancestor_of(c): return true
	var is_object := whole is not MapRoot and (whole is CollisionObject3D or whole.get_script() != null)      # not just a folder in the map
	return is_object and whole.is_ancestor_of(c)

func _set_focus(it: Interactable) -> void:
	var prompt := it.get_prompt(_p) if it else &""
	if it == focus and prompt == _prompt: return
	if it != focus: _armed = false; _set_progress(0.0)
	focus = it; _prompt = prompt; Events.focus_changed.emit(it, prompt)

func _set_progress(f: float) -> void:
	if f == _progress: return
	_progress = f; Events.interact_progress.emit(f)

# ---------------------------------------------------------------- doors
## A tap swings a door and holding the key eases it; the door itself does both. The wheel sets the leaf to
## the centimetre, for looking through a gap without letting go of anything else.
func holds_wheel() -> bool: return door() != null or Time.get_ticks_msec() - _wheel_at < 2500
func door() -> Door:
	var n: Node = focus
	while n and not n is Door: n = n.get_parent()
	return n as Door

## Opening a gap moves the leaf out from under the eye, so the hand stays on it for a moment.
func _nudge_door(notches: float) -> void:
	var now := Time.get_ticks_msec(); var it := door()
	if it == null and is_instance_valid(_leaf) and now - _wheel_at < 2500 and _p.global_position.distance_to(_leaf.passage_centre()) < REACH: it = _leaf
	if it == null or it.locked: return
	if now - _wheel_at > 900 or it != _leaf: _wheel_goal = it.openness
	_leaf = it; _wheel_at = now; _wheel_goal = clampf(_wheel_goal + notches * NOTCH, 0.0, 1.0); it.request_ajar(_p, _wheel_goal, true)
