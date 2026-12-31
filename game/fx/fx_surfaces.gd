class_name FxSurfaces
## What a bullet throws off each surface.
## puff [count, colour, start size, end size, opacity, speed, life]   chips [count, colour a, colour b, size (alpha 1 = metal)]
## glance: how flat a round must come in to whine off, as the cosine to the normal: 0.5 is 30 degrees above the surface
const _CONCRETE := {decal = &"concrete", size = 0.15, puff = [5.0, Color(0.58, 0.565, 0.54), 0.035, 0.42, 0.34, 1.9, 1.15], chips = [13.0, Color(0.52, 0.51, 0.48, 0), Color(0.68, 0.66, 0.62, 0), Vector3(0.0052, 0.0034, 0.0046)], sparks = 1.6, sound = &"impact_concrete", glance = 0.45}
const TABLE := {
	&"concrete": _CONCRETE,
	&"stone": {decal = &"concrete", size = 0.13, tint = Color(0.88, 0.88, 0.90), puff = [3.6, Color(0.55, 0.55, 0.55), 0.03, 0.34, 0.28, 1.9, 1.0], chips = [12.0, Color(0.42, 0.42, 0.42, 0), Color(0.62, 0.62, 0.61, 0), Vector3(0.0048, 0.0032, 0.0044)], sparks = 3.0, sound = &"impact_stone", glance = 0.5},
	&"plaster": {decal = &"plaster", size = 0.12, puff = [6.0, Color(0.74, 0.73, 0.70), 0.03, 0.46, 0.36, 1.7, 1.35], chips = [11.0, Color(0.80, 0.79, 0.76, 0), Color(0.64, 0.61, 0.56, 0), Vector3(0.0060, 0.0024, 0.0050)], sound = &"impact_plaster"},
	&"wood": {decal = &"wood", size = 0.11, grain = true, puff = [2.6, Color(0.46, 0.37, 0.27), 0.025, 0.26, 0.20, 1.5, 0.8], chips = [12.0, Color(0.60, 0.44, 0.28, 0), Color(0.42, 0.28, 0.17, 0), Vector3(0.0015, 0.0015, 0.0160)], sound = &"impact_wood"},
	&"metal": {decal = &"metal", size = 0.075, puff = [1.2, Color(0.42, 0.42, 0.42), 0.02, 0.18, 0.14, 1.5, 0.6], chips = [2.0, Color(0.35, 0.35, 0.35, 1), Color(0.6, 0.6, 0.6, 1), Vector3(0.0016, 0.0009, 0.0026)], sparks = 15.0, sound = &"impact_metal", glance = 0.65},
	&"glass": {decal = &"glass", size = 0.17, puff = [1.4, Color(0.66, 0.70, 0.70), 0.02, 0.22, 0.13, 1.8, 0.6], bits = 16.0, sound = &"impact_glass"},
	&"tile": {decal = &"tile", size = 0.16, puff = [3.2, Color(0.70, 0.68, 0.65), 0.03, 0.32, 0.27, 1.8, 0.9], chips = [13.0, Color(0.82, 0.81, 0.78, 0), Color(0.62, 0.57, 0.50, 0), Vector3(0.0062, 0.0020, 0.0052)], sparks = 1.0, sound = &"impact_tile", glance = 0.4},
	&"vinyl": {decal = &"polymer", size = 0.075, puff = [1.8, Color(0.52, 0.51, 0.49), 0.02, 0.22, 0.18, 1.3, 0.8], chips = [5.0, Color(0.46, 0.45, 0.43, 0), Color(0.60, 0.59, 0.56, 0), Vector3(0.0030, 0.0012, 0.0030)], sound = &"impact_vinyl"},
	&"plastic": {decal = &"polymer", size = 0.070, puff = [1.4, Color(0.45, 0.45, 0.45), 0.02, 0.18, 0.14, 1.3, 0.6], chips = [7.0, Color(0.22, 0.22, 0.23, 0), Color(0.46, 0.46, 0.46, 0), Vector3(0.0040, 0.0010, 0.0032)], sound = &"impact_plastic"},
	&"carpet": {decal = &"fabric", size = 0.080, puff = [2.6, Color(0.40, 0.38, 0.35), 0.02, 0.26, 0.20, 0.9, 1.2], chips = [4.0, Color(0.30, 0.28, 0.26, 0), Color(0.42, 0.40, 0.37, 0), Vector3(0.0008, 0.0008, 0.0050)], sound = &"impact_carpet"},
	&"fabric": {decal = &"fabric", size = 0.070, puff = [3.0, Color(0.52, 0.51, 0.49), 0.02, 0.28, 0.17, 0.8, 1.5], chips = [5.0, Color(0.62, 0.61, 0.58, 0), Color(0.45, 0.44, 0.42, 0), Vector3(0.0007, 0.0007, 0.0055)], sound = &"impact_fabric"},
	&"paper": {decal = &"fabric", size = 0.060, puff = [1.4, Color(0.60, 0.58, 0.54), 0.02, 0.20, 0.12, 0.9, 0.9], chips = [8.0, Color(0.76, 0.74, 0.69, 0), Color(0.58, 0.50, 0.38, 0), Vector3(0.0062, 0.0004, 0.0048)], sound = &"impact_paper"},
	&"soil": {decal = &"soil", size = 0.16, puff = [3.4, Color(0.24, 0.20, 0.16), 0.03, 0.34, 0.30, 1.6, 1.0], chips = [16.0, Color(0.12, 0.095, 0.07, 0), Color(0.22, 0.175, 0.13, 0), Vector3(0.0062, 0.0050, 0.0060)], sound = &"impact_soil"},
	&"wet": {puff = [2.0, Color(0.50, 0.53, 0.55), 0.03, 0.26, 0.20, 2.2, 0.55], drops = 22.0, sound = &"impact_wet"},
	&"flesh": {sound = &"impact_flesh"},
}
static func of(surface: StringName) -> Dictionary: return TABLE.get(surface, _CONCRETE)
