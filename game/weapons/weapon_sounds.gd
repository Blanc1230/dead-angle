class_name WeaponSounds
## Names the handling sounds and how far each one carries for the AI. Playback belongs to AudioDirector.
## event -> [bank id, loudness in metres heard by the AI (0 = none)]. The bank already levels every sound.
const TABLE := {
	&"draw": [&"weapon_draw", 0.0], &"holster": [&"weapon_holster", 0.0], &"selector": [&"weapon_selector", 0.0],
	&"dry_fire": [&"weapon_dry", 4.0], &"mag_check": [&"weapon_rattle", 0.0], &"empty_pouch": [&"weapon_rattle", 0.0],
	&"mag_release": [&"mag_release", 3.0], &"mag_out": [&"mag_out", 5.0], &"mag_pouch": [&"mag_pouch", 0.0], &"mag_guide": [&"mag_guide", 0.0], &"mag_in": [&"mag_in", 7.0],
	&"charge_back": [&"bolt_back", 7.0], &"bolt_release": [&"bolt_release", 9.0], &"slide_release": [&"slide_release", 8.0],
	&"shell_touch": [&"shell_touch", 0.0], &"shell_in": [&"shell_in", 6.0], &"pump_back": [&"pump_back", 11.0], &"pump_forward": [&"pump_forward", 11.0],
	&"pin": [&"utility_pin", 4.0], &"throw": [&"utility_throw", 0.0], &"wrap": [&"dressing_wrap", 3.0], &"wrap_end": [&"dressing_tear", 3.0],
}
const SOFT: Array[StringName] = [&"carpet", &"fabric", &"soil", &"flesh", &"paper"]      ## floors that swallow a falling object
static func play(event: StringName, _data: WeaponData, position: Vector3, by: Node) -> void:
	var e: Array = TABLE.get(event, [])
	if e.is_empty(): push_error("Unknown weapon sound %s" % event); return
	AudioDirector.play_first_person(e[0])
	if e[1] > 0.0: Events.noise.emit(position, e[1], &"object", by)
