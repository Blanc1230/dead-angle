class_name DoorStyle
## Dimensions, finishes and behaviour of every door style. All lengths in metres.
const STYLES := {
	&"walnut": {frame = &"walnut_dark", leaf = &"walnut", grain = true, metal = &"steel", t = 0.045, fj = 0.022, cw = 0.045, ct = 0.012, handle = &"long_pull", surface = &"wood", weight = 1.0, sound = &"wood"},
	&"office_wood": {frame = &"oak", leaf = &"oak", grain = true, metal = &"alu", t = 0.042, fj = 0.022, cw = 0.055, ct = 0.012, handle = &"lever_rose", surface = &"wood", weight = 0.9, sound = &"wood", grooves = [0.72, 1.42]},
	&"steel_fire": {frame = &"fire_frame", leaf = &"fire_paint", metal = &"steel_worn", t = 0.050, fj = 0.020, cw = 0.050, ct = 0.014, handle = &"lever_plate", surface = &"metal", weight = 1.7, sound = &"metal", kick = 0.20, closer = true, seams = true},
	&"hospital": {frame = &"ward_frame", leaf = &"ward_laminate", metal = &"steel", t = 0.044, fj = 0.020, cw = 0.048, ct = 0.012, handle = &"lever_return", surface = &"wood", weight = 1.0, sound = &"hospital", kick = 0.25, vision = Vector2(0.15, 0.62), vision_y = 1.50, edge = true},
	&"hospital_double": {frame = &"ward_frame", leaf = &"ward_laminate", metal = &"steel", t = 0.044, fj = 0.020, cw = 0.048, ct = 0.012, handle = &"push_plate", surface = &"wood", weight = 1.1, sound = &"swing", kick = 0.42, vision = Vector2(0.22, 0.62), vision_y = 1.50, bumper = 0.86, double = true, edge = true},
	&"glass_office": {frame = &"alu", leaf = &"alu", metal = &"steel", t = 0.012, fj = 0.014, cw = 0.030, ct = 0.008, handle = &"tube_pull", surface = &"glass", weight = 0.9, sound = &"glass", glass = true},
	&"garage_side": {frame = &"garage_frame", leaf = &"garage_paint", metal = &"steel_worn", t = 0.044, fj = 0.020, cw = 0.045, ct = 0.014, handle = &"lever_black", surface = &"metal", weight = 1.25, sound = &"metal", louvre = Vector2(0.50, 0.32), louvre_y = 0.42, ribs = true},
	&"restroom": {frame = &"rest_frame", leaf = &"rest_laminate", metal = &"steel", t = 0.040, fj = 0.020, cw = 0.048, ct = 0.012, handle = &"lever_rose", surface = &"wood", weight = 0.85, sound = &"hospital", kick = 0.18, louvre = Vector2(0.42, 0.20), louvre_y = 0.36, sign = true, edge = true},
}
const HANDLE_Y := 1.02
const GAP := 0.003
static func of(id: StringName) -> Dictionary:
	if not STYLES.has(id): push_error("Door style %s does not exist" % id); return STYLES[&"office_wood"]
	return STYLES[id]
static func has_lever(handle: StringName) -> bool: return String(handle).begins_with("lever")
