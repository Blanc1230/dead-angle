extends "res://qa/tools/player_common.gd"
## The two main mouse buttons on a Mac: with Ctrl held the engine reports the left one as the right one. The hardware state is played here.
var real := 0
var L := MOUSE_BUTTON_MASK_LEFT
var R := MOUSE_BUTTON_MASK_RIGHT
var i: PlayerInput
## What the hardware says from now on, and the event the engine makes of it.
func click(state: int, index: MouseButton, down: bool, ctrl := false) -> void:
	real = state; var e := InputEventMouseButton.new(); e.button_index = index; e.pressed = down; e.ctrl_pressed = ctrl; Input.parse_input_event(e); Input.flush_buffered_events(); i._input(e)
func next() -> PlayerCommand:
	var c := i.poll(0.01); await get_tree().process_frame; return c             # like in the game: events first, then the poll in the same frame
func expect(name_: String, c: PlayerCommand, aim: bool, held: bool, pressed: bool) -> void: ok(name_, c.aim == aim and c.fire_held == held and c.fire_pressed == pressed, "aim %s, held %s, pressed %s" % [c.aim, c.fire_held, c.fire_pressed])
func run() -> void:
	await spawn(Vector3(0, 0.02, 0)); Game.state = Game.State.PLAYING; i = p.get_node("Input"); i.set_process_input(false)
	i.buttons = func() -> int: return real
	await next()
	while Engine.is_in_physics_frame(): await get_tree().process_frame                       # there a click counts from the next step on
	click(L, MOUSE_BUTTON_LEFT, true); expect("the left button fires", await next(), false, true, true); expect("holding it is one press", await next(), false, true, false)
	click(0, MOUSE_BUTTON_LEFT, false); expect("released", await next(), false, false, false)
	click(R, MOUSE_BUTTON_RIGHT, true); expect("the right button aims", await next(), true, false, false)
	click(L | R, MOUSE_BUTTON_RIGHT, true, true); expect("Ctrl + left while aiming fires and keeps aiming", await next(), true, true, true); expect("and is one press", await next(), true, true, false)
	click(R, MOUSE_BUTTON_RIGHT, false, true); expect("letting go of the left keeps aiming", await next(), true, false, false)
	click(L | R, MOUSE_BUTTON_LEFT, true); expect("without Ctrl again the left button fires", await next(), true, true, true)
	click(0, MOUSE_BUTTON_RIGHT, false); click(0, MOUSE_BUTTON_LEFT, false); expect("both released", await next(), false, false, false)
	click(L, MOUSE_BUTTON_RIGHT, true, true); expect("Ctrl + left fires and does not aim", await next(), false, true, true); expect("and goes on firing", await next(), false, true, false)
	click(0, MOUSE_BUTTON_RIGHT, false, true); expect("Ctrl + left released", await next(), false, false, false); ok("the engine is asked again", not i._ctrl_click)
	click(L, MOUSE_BUTTON_RIGHT, true, true); real = 0; click(0, MOUSE_BUTTON_RIGHT, false, true); expect("a very short tap with Ctrl fires once", await next(), false, false, true); expect("only once", await next(), false, false, false)
	click(R, MOUSE_BUTTON_RIGHT, true, true); expect("the real right button with Ctrl aims", await next(), true, false, false); click(0, MOUSE_BUTTON_RIGHT, false, true); expect("released", await next(), false, false, false)
	click(L, MOUSE_BUTTON_LEFT, true); await next(); click(L | R, MOUSE_BUTTON_RIGHT, true, true); expect("the right button with Ctrl while firing aims, no second press", await next(), true, true, false)
	click(0, MOUSE_BUTTON_RIGHT, false, true); click(0, MOUSE_BUTTON_LEFT, false); await next()
	Settings._values[&"controls/aim_toggle"] = true
	click(L, MOUSE_BUTTON_RIGHT, true, true); expect("switched aiming: Ctrl + left does not raise the sight", await next(), false, true, true); click(0, MOUSE_BUTTON_RIGHT, false, true); await next()
	click(R, MOUSE_BUTTON_RIGHT, true); expect("the right button raises it", await next(), true, false, false); click(0, MOUSE_BUTTON_RIGHT, false); expect("and it stays", await next(), true, false, false)
	click(L, MOUSE_BUTTON_RIGHT, true, true); expect("Ctrl + left with the sight up", await next(), true, true, true); click(0, MOUSE_BUTTON_RIGHT, false, true); expect("still up", await next(), true, false, false)
	p.weapons.equip(Game.weapons[&"tern9"], Game.weapons[&"lode9"], &"flash", Game.difficulties[&"regular"])
	var swaps := 0; var moved := 0.0
	for n in 60:                                # one long swipe that glides on, then a pause, then another
		var g := InputEventPanGesture.new(); g.delta = Vector2(0, -0.4 if n < 14 else (-0.05 if n < 20 else 0.0)); if g.delta.y != 0.0: i._input(g)
		var c := await next(); swaps += int(c.slot != 0); moved += i.wheel
	ok("one swipe changes the weapon once", swaps == 1, "%d changes" % swaps); ok("a swipe turns the wheel for doors", moved > 2.0, "%.1f notches" % moved)
	for n in 6: var g := InputEventPanGesture.new(); g.delta = Vector2(0, 0.4); i._input(g); swaps += int((await next()).slot != 0)
	ok("the next swipe changes it back", swaps == 2, "%d changes" % swaps)
	Game.state = Game.State.PAUSED; click(L, MOUSE_BUTTON_RIGHT, true, true); await next(); ok("nothing is remembered from the menu", not i._ctrl_click and i._taps == 0); click(0, MOUSE_BUTTON_RIGHT, false, true)
	print("HARDWARE STATE ", DisplayServer.mouse_get_button_state()); print("RESULT failures=%d" % bad)
