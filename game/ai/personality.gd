class_name Personality
extends RefCounted
## Six ways of being a person with a gun. These numbers bend decisions and a little how soon they notice something, never health.
const IDS: Array[StringName] = [&"cautious", &"nervous", &"aggressive", &"defensive", &"experienced", &"unpredictable"]
var id: StringName = &"cautious"
var curiosity := 0.5       ## goes to look at small things
var caution := 0.5         ## length of pauses, care at doors and corners
var aggression := 0.5      ## pushes and flanks
var cover_need := 0.5      ## how much standing in the open bothers them
var nerve := 0.5           ## keeps going when hurt or under fire
var trigger := 0.1         ## fires at things that are not identified
var commitment := 0.5      ## clings to the first guess
var chaos := 0.1           ## random part of every decision
var talk := 0.5
var alert := 1.0           ## how soon they notice what is in front of their eyes, and a little of it how well they hear
var reaction := 1.0        ## factor on the difficulty's reaction time
var settle := 1.0          ## factor on the time aim needs to settle
var burst := Vector2i(2, 4)
var burst_pause := Vector2(0.45, 0.95)
var weapons := {&"tern9": 3.0, &"kitec": 3.0, &"halden6": 2.0, &"orsk12": 1.0, &"lode9": 1.0}

const TABLE := {
	&"cautious": {alert = 1.10, curiosity = 0.45, caution = 0.9, aggression = 0.2, cover_need = 0.85, nerve = 0.45, trigger = 0.05, commitment = 0.35, chaos = 0.08, talk = 0.6, reaction = 1.05, settle = 0.95, burst = Vector2i(2, 3), burst_pause = Vector2(0.6, 1.2)},
	&"nervous": {alert = 1.18, curiosity = 0.3, caution = 0.6, aggression = 0.3, cover_need = 0.65, nerve = 0.12, trigger = 0.7, commitment = 0.55, chaos = 0.22, talk = 0.95, reaction = 0.92, settle = 1.45, burst = Vector2i(4, 9), burst_pause = Vector2(0.25, 0.7), weapons = {&"tern9": 4.0, &"kitec": 2.0, &"lode9": 3.0}},
	&"aggressive": {alert = 0.86, curiosity = 0.8, caution = 0.15, aggression = 0.95, cover_need = 0.25, nerve = 0.85, trigger = 0.3, commitment = 0.85, chaos = 0.1, talk = 0.7, reaction = 0.95, settle = 1.15, burst = Vector2i(3, 6), burst_pause = Vector2(0.3, 0.7), weapons = {&"tern9": 3.0, &"kitec": 3.0, &"orsk12": 4.0}},
	&"defensive": {alert = 1.00, curiosity = 0.2, caution = 0.7, aggression = 0.08, cover_need = 0.95, nerve = 0.65, trigger = 0.12, commitment = 0.5, chaos = 0.06, talk = 0.45, reaction = 1.0, settle = 0.85, burst = Vector2i(2, 4), burst_pause = Vector2(0.5, 1.0), weapons = {&"halden6": 4.0, &"kitec": 2.0, &"orsk12": 2.0}},
	&"experienced": {alert = 1.15, curiosity = 0.6, caution = 0.65, aggression = 0.55, cover_need = 0.7, nerve = 0.8, trigger = 0.03, commitment = 0.2, chaos = 0.03, talk = 0.35, reaction = 0.9, settle = 0.8, burst = Vector2i(2, 3), burst_pause = Vector2(0.4, 0.75), weapons = {&"halden6": 3.0, &"kitec": 3.0, &"tern9": 2.0}},
	&"unpredictable": {alert = 0.92, curiosity = 0.55, caution = 0.35, aggression = 0.6, cover_need = 0.4, nerve = 0.55, trigger = 0.35, commitment = 0.6, chaos = 0.55, talk = 0.5, reaction = 1.0, settle = 1.1, burst = Vector2i(1, 8), burst_pause = Vector2(0.2, 1.4)},
}

static func make(want: StringName, rng: RandomNumberGenerator) -> Personality:
	var p := Personality.new(); p.id = want if TABLE.has(want) else IDS[rng.randi() % IDS.size()]
	var t: Dictionary = TABLE[p.id]
	for k: StringName in t:
		var v: Variant = t[k]
		# nobody is a textbook case: every trait moves a little
		p.set(k, clampf(v + rng.randf_range(-0.07, 0.07), 0.0, 1.6) if v is float else v)
	return p

## Ears differ less than attention does.
func ears() -> float: return lerpf(1.0, alert, 0.35)

func pick_weapon(available: Dictionary, rng: RandomNumberGenerator) -> StringName:
	var total := 0.0
	for k: StringName in weapons:
		if available.has(k): total += weapons[k]
	var r := rng.randf() * total
	for k: StringName in weapons:
		if not available.has(k): continue
		r -= weapons[k]
		if r <= 0.0: return k
	return available.keys()[0] if not available.is_empty() else &""
