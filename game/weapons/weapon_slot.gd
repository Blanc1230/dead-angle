class_name WeaponSlot
extends RefCounted
## One carried weapon and its exact ammunition state. Rounds only ever move between the four places
## counted by total(), so nothing can be created or lost.
var data: WeaponData
var view: WeaponView
var magazine := 0               ## rounds in the seated magazine or tube, without the chambered one
var spare := 0                  ## loose reserve
var chambered := false
var fired := 0
var mag_in := true              ## false between removing the old magazine and seating the new one
var needs_cycle := false        ## action must be worked by hand before the next shot
var mode_index := 0
func _init(d: WeaponData, ammo_factor := 1.0) -> void:
	data = d
	magazine = d.magazine; chambered = true
	spare = roundi(d.spare_magazines * d.magazine * ammo_factor)
	mode_index = maxi(d.modes.size() - 1, 0)   # the fastest mode the weapon offers
func mode() -> WeaponData.Mode: return data.modes[mode_index] if data.modes.size() else WeaponData.Mode.SEMI
func total() -> int: return magazine + spare + fired + (1 if chambered else 0)
func loaded() -> int: return magazine + (1 if chambered else 0)
## Fires the chambered round. Self-loading actions feed the next one at once, a pump does not.
func consume() -> void:
	chambered = false; fired += 1
	if mode() == WeaponData.Mode.PUMP: needs_cycle = true
	else: feed()
func feed() -> void:
	needs_cycle = false
	if not chambered and mag_in and magazine > 0: magazine -= 1; chambered = true
func pull_magazine() -> int:
	var left := magazine; spare += magazine; magazine = 0; mag_in = false; return left
func seat_magazine() -> void:
	var n := mini(spare, data.magazine); magazine = n; spare -= n; mag_in = true
func load_shell() -> void:
	if spare > 0 and magazine < data.magazine: spare -= 1; magazine += 1
func load_chamber() -> void:
	if spare > 0 and not chambered: spare -= 1; chambered = true; needs_cycle = false
func can_reload() -> bool:
	return spare > 0 and (not mag_in or magazine < data.magazine)
