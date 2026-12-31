class_name PlayerInput
extends Node
## Turns keyboard and mouse into a PlayerCommand. Replaced by a bot during automated tests.
const RADIANS_PER_COUNT := 0.0012    ## at sensitivity 1.0: 360 degrees in about 5200 counts
const MAIN := MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT
const SWIPE := 0.5                    ## wheel notches per unit of a swipe
const SMOOTH_TIME := 0.055           ## time constant at full smoothing

var wheel := 0.0                     ## notches since the last frame, read by the interaction script
var _look := Vector2.ZERO            ## mouse counts not yet delivered
var _notches := 0.0
var _swipe := 0.0                    ## two fingers on a trackpad or a Magic Mouse arrive as a gesture, not as a wheel
var _swiped := 0.0                   ## sum of the present swipe; one swipe changes the weapon once, however long it glides on
var _swipe_rest := 0.0
var _smooth := Vector2.ZERO
var _aim := false; var _crouch := false; var _lean := 0
## With Ctrl held the engine reports the left button as the right one on a Mac, and Ctrl is the key for crouching: whoever crouched and fired
## raised the sight instead. From such a click until both buttons are up again the hardware is asked. -1 where that is not needed.
var buttons := func() -> int: return DisplayServer.mouse_get_button_state() if OS.get_name() == "macOS" and not QA.is_active() else -1
var _ctrl_click := false
var _real := -1                      ## hardware state at the last poll, as a mask
var _taps := 0                       ## main buttons that went down in such a click since the last poll, however short
var _before := {}                    ## action -> held at the last poll
var _let_go := true                  ## the button that began or continued the mission is still down; it must come up before it can fire
var _p: Player

func _ready() -> void:
	_p = get_parent(); Events.game_state_changed.connect(func(s: int) -> void: if s != Game.State.PLAYING: _let_go = true)

func _input(e: InputEvent) -> void:
	if not _p or not Game.is_playing(): return
	if e is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or QA.is_active(): _look += (e as InputEventMouseMotion).screen_relative / Settings.mouse_scale()
	elif e is InputEventPanGesture: _swipe -= (e as InputEventPanGesture).delta.y * SWIPE
	elif e is InputEventMouseButton and e.pressed and not Settings.on_mac and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and (e as InputEventMouseButton).factor < 1.0:
		_swipe += (e as InputEventMouseButton).factor * (1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0)      # the touchpad of a Windows laptop turns the wheel in many small steps
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: _notches += maxf((e as InputEventMouseButton).factor, 0.25)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN: _notches -= maxf((e as InputEventMouseButton).factor, 0.25)
		elif e.button_index == MOUSE_BUTTON_RIGHT and (e as InputEventMouseButton).ctrl_pressed:
			var now: int = buttons.call()
			if now >= 0: _ctrl_click = true; _taps |= MOUSE_BUTTON_MASK_RIGHT if now & ~maxi(_real, 0) == MOUSE_BUTTON_MASK_RIGHT else MOUSE_BUTTON_MASK_LEFT

func poll(delta: float) -> PlayerCommand:
	var c := PlayerCommand.new()
	var turned := _notches != 0.0 or _swipe_ended(delta); wheel = _notches + _swipe; _notches = 0.0; _swipe = 0.0
	_real = buttons.call(); var taps := _taps; _taps = 0
	if taps == 0 and _real & MAIN == 0 and not Input.get_mouse_button_mask() & MAIN or not Game.is_playing(): _ctrl_click = false
	if not Game.is_playing(): _look = Vector2.ZERO; _smooth = Vector2.ZERO; _aim = false; wheel = 0.0; c.crouch = _crouch; return c
	c.move = Input.get_vector(&"move_left", &"move_right", &"move_back", &"move_forward")
	c.look = _take_look(delta)
	c.sprint = Input.is_action_pressed(&"sprint")
	if _let_go: _let_go = _held(&"fire"); taps = 0
	if not _let_go: c.fire_held = _held(&"fire"); c.fire_pressed = _hit(&"fire", taps)
	c.reload = Input.is_action_just_pressed(&"reload"); c.vault = Input.is_action_just_pressed(&"vault")
	c.interact_pressed = Input.is_action_just_pressed(&"interact"); c.interact_held = Input.is_action_pressed(&"interact")
	c.utility = Input.is_action_just_pressed(&"utility"); c.fire_mode = Input.is_action_just_pressed(&"fire_mode"); c.flashlight = Input.is_action_just_pressed(&"flashlight")
	if Input.is_action_just_pressed(&"weapon_primary"): c.slot = 1
	elif Input.is_action_just_pressed(&"weapon_secondary"): c.slot = 2
	elif turned and not _p.interaction.holds_wheel() and _p.weapons.current: c.slot = 2 if _p.weapons.current.slot == 1 else 1
	_held_or_toggled(c, taps)
	for a: StringName in [&"fire", &"aim"]: _before[a] = _held(a)
	return c

## Is the action held, did it just begin? As the engine says, except during a click with Ctrl.
func _held(a: StringName) -> bool:
	if not _ctrl_click: return Input.is_action_pressed(a)
	for e in InputMap.action_get_events(a):
		var m := e as InputEventMouseButton; var k := e as InputEventKey
		if k and Input.is_physical_key_pressed(k.physical_keycode): return true
		if m and (_real if m.button_index <= MOUSE_BUTTON_RIGHT else Input.get_mouse_button_mask()) & (1 << (m.button_index - 1)): return true
	return false
func _hit(a: StringName, taps: int) -> bool:
	if not _ctrl_click: return Input.is_action_just_pressed(a)
	for e in InputMap.action_get_events(a):
		if e is InputEventMouseButton and (e as InputEventMouseButton).button_index <= MOUSE_BUTTON_RIGHT and taps & (1 << ((e as InputEventMouseButton).button_index - 1)): return true
	return _held(a) and not _before.get(a, false)

## True once per swipe, when it has gone far enough to be meant.
func _swipe_ended(delta: float) -> bool:
	if _swipe == 0.0: _swipe_rest -= delta; _swiped = 0.0 if _swipe_rest <= 0.0 else _swiped; return false
	_swipe_rest = 0.25
	if _swiped == INF or not Settings.WHEEL[0] in Settings.bindings[&"weapon_swap"]: return false
	_swiped += _swipe
	if absf(_swiped) < 0.6: return false
	_swiped = INF; return true

func refresh_move(c: PlayerCommand) -> void:
	c.move = Input.get_vector(&"move_left", &"move_right", &"move_back", &"move_forward") if Game.is_playing() else Vector2.ZERO

func _held_or_toggled(c: PlayerCommand, taps: int) -> void:
	if Settings.get_value(&"controls/aim_toggle"):
		if _hit(&"aim", taps): _aim = not _aim
		if c.sprint and c.move.y > 0.5: _aim = false
	else: _aim = _held(&"aim")
	if Settings.get_value(&"controls/crouch_toggle"):
		if Input.is_action_just_pressed(&"crouch"): _crouch = not _crouch
		elif c.sprint and c.move.y > 0.5 and Input.is_action_just_pressed(&"sprint"): _crouch = false     # sprinting is a request to stand
	else: _crouch = Input.is_action_pressed(&"crouch")
	if Settings.get_value(&"controls/lean_toggle"):
		for side: int in [-1, 1]:
			if Input.is_action_just_pressed(&"lean_left" if side < 0 else &"lean_right"): _lean = 0 if _lean == side else side
		if c.sprint and c.move.y > 0.5: _lean = 0
		c.lean = _lean
	else: _lean = 0; c.lean = Input.get_axis(&"lean_left", &"lean_right")
	c.aim = _aim; c.crouch = _crouch

## Counts become radians here, once, so that sensitivity, zoom and inversion have a single home.
func _take_look(delta: float) -> Vector2:
	var s: float = Settings.get_value(&"controls/smoothing"); var out := _look; _look = Vector2.ZERO
	if s > 0.0:
		_smooth += out; out = _smooth * (1.0 - exp(-delta / (s * SMOOTH_TIME))); _smooth -= out
	else: out += _smooth; _smooth = Vector2.ZERO
	var k: float = RADIANS_PER_COUNT * float(Settings.get_value(&"controls/sensitivity")) * _p.rig.aim_sensitivity()
	return Vector2(out.x, -out.y * (-1.0 if Settings.get_value(&"controls/invert_y") else 1.0)) * k
