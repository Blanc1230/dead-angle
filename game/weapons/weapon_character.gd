extends RefCounted
## What makes one weapon feel unlike another beyond its size of kick: who holds it, where its mass sits, how its
## action works. Times in seconds, angles in degrees, lengths in metres. Peaks of the kick itself are in WeaponData.
var answer := Vector2(0.042, 0.068)       ## when the hands push back, earliest and latest
var hold := Vector2(0.26, 0.42)           ## share of the muzzle rise they take back
var shoulder := 7.5                       ## rad/s, rocking of the upper body
var push := 0.34                          ## share of the rearward travel the body gives way
var cheek := 0.55                         ## share of the travel left while aiming: the head rides on the stock
var wander := 0.52                        ## how unruly the sideways force is, 0 repeats itself
var drift := 0.10                         ## side the weapon likes to walk to, right is positive
var roll := 1.0                           ## torque around the bore against the data value
var rear := Vector2.ZERO                  ## action stops at the rear: [pitch, back]
var shut := Vector2.ZERO                  ## action closes: [pitch, back]
var swing := 1.0                          ## moment of inertia felt when turning, 1 = rifle
var flutter := 1.0                        ## speed of the living motion: light things tremble, heavy ones wallow
var sway := 1.0                           ## size of the living motion
var step := 1.0                           ## size of the walk cycle
var cant := 1.0                           ## roll in the walk cycle
static func of(d: WeaponData) -> RefCounted:
	var c := new()
	match d.class_key:
		&"WCLASS_SMG":        # light, muffled, high cadence: a quick patter that hardly leaves the target
			c.answer = Vector2(0.026, 0.040); c.hold = Vector2(0.34, 0.46); c.shoulder = 10.5; c.push = 0.22; c.wander = 0.42; c.drift = 0.22; c.roll = 0.8
			c.rear = Vector2(0.05, 0.0013); c.shut = Vector2(-0.12, -0.0016); c.swing = 0.80; c.flutter = 1.25; c.sway = 0.85; c.step = 0.88
		&"WCLASS_RIFLE":      # mass and a long barrel: one even push, straight back, no ringing
			c.answer = Vector2(0.050, 0.070); c.hold = Vector2(0.24, 0.32); c.shoulder = 6.8; c.push = 0.42; c.wander = 0.30; c.drift = 0.12; c.roll = 0.75
			c.rear = Vector2(0.06, 0.0012); c.shut = Vector2(-0.10, -0.0014); c.swing = 1.12; c.flutter = 0.85; c.sway = 0.95; c.step = 1.05
		&"WCLASS_COMPACT":    # mass behind the hand, muzzle near it: jumps, twists and rings
			c.answer = Vector2(0.030, 0.062); c.hold = Vector2(0.22, 0.50); c.shoulder = 9.0; c.push = 0.26; c.wander = 0.74; c.drift = -0.08; c.roll = 1.55
			c.rear = Vector2(0.10, 0.0022); c.shut = Vector2(-0.24, -0.0026); c.swing = 0.84; c.flutter = 1.12; c.sway = 1.0; c.step = 0.95; c.cant = 1.35
		&"WCLASS_PISTOL":     # nothing but wrists: flips at once, the closing slide throws the muzzle down again
			c.cheek = 0.95; c.answer = Vector2(0.058, 0.078); c.hold = Vector2(0.44, 0.56); c.shoulder = 12.0; c.push = 0.16; c.wander = 0.55; c.drift = 0.05; c.roll = 1.25
			c.rear = Vector2(0.35, 0.0022); c.shut = Vector2(-1.05, -0.0040); c.swing = 0.48; c.flutter = 1.45; c.sway = 1.05; c.step = 0.80; c.cant = 0.7
		&"WCLASS_SHOTGUN":    # a slow heavy shove that moves the whole person, and time before the next one
			c.answer = Vector2(0.095, 0.130); c.hold = Vector2(0.16, 0.24); c.shoulder = 4.6; c.push = 0.55; c.wander = 0.38; c.drift = 0.16; c.roll = 1.1
			c.swing = 1.28; c.flutter = 0.72; c.sway = 1.15; c.step = 1.22; c.cant = 1.25
	return c
