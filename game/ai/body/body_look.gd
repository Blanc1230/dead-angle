class_name BodyLook
extends RefCounted
## Who they are: which avatar, which gear, which colours. Materials are shared between bodies; tints are instance parameters.
const TEX := "res://assets/characters/tex/"
const _NAT := Color(1, 1, 1, 0)
const _KIT: Array[Color] = [Color(0.47, 0.39, 0.29), Color(0.33, 0.35, 0.27), Color(0.17, 0.17, 0.175), Color(0.36, 0.36, 0.35)]   ## coyote, olive, black, grey
const _BLACK: Array[Color] = [Color(0.16, 0.16, 0.165)]
const _HANDS: Array[Color] = [Color(0.16, 0.16, 0.165, 1), Color(0.40, 0.33, 0.25, 1), Color(0.27, 0.28, 0.23, 1)]
## mesh: avatar, gear: extra meshes, kit: colours of the fabric gear, top / low: tints of upper cloth and trousers (alpha = how much of the original
## hue goes), hat: tint of headwear that is part of the head, gloves: possible colours, vest: the chest counts as armoured, tall: height range.
const LOOKS: Array[Dictionary] = [
	{name = "jacket", mesh = &"jacket", top = [_NAT, Color(0.80, 0.72, 0.62, 0.5), Color(0.56, 0.62, 0.74, 0.7)], low = [_NAT, Color(0.55, 0.55, 0.57, 0.9), Color(0.80, 0.74, 0.66, 0.9)]},
	{name = "denim shirt, carrier, cap", mesh = &"denim", gear = [&"gear_carrier_denim", &"gear_belt_denim"], kit = _KIT, vest = true, gloves = _HANDS, top = [Color(0.72, 0.76, 0.80, 0.5), Color(0.56, 0.58, 0.48, 0.9), Color(0.50, 0.50, 0.52, 0.95)], low = [_NAT, Color(0.85, 0.75, 0.60, 0.95), Color(0.42, 0.42, 0.44, 0.9)], hat = [Color(0.62, 0.58, 0.50, 0.5), Color(0.24, 0.24, 0.25, 1.0), Color(0.42, 0.44, 0.35, 1.0)]},
	{name = "flannel, beanie, rig", mesh = &"flannel", gear = [&"gear_rig_flannel"], kit = [_KIT[1], _KIT[0]], top = [Color(0.80, 0.70, 0.62, 0.45), Color(0.74, 0.86, 0.78, 0.92), Color(0.75, 0.83, 0.95, 0.95)], low = [_NAT, Color(0.62, 0.62, 0.62, 0.8)], hat = [_NAT, Color(0.80, 0.85, 0.70, 0.6)]},
	{name = "soft armour", mesh = &"vest", gear = [&"gear_headset_vest", &"gear_belt_vest"], kit = _BLACK, vest = true, gloves = _HANDS, top = [Color(0.36, 0.38, 0.33, 0.9), Color(0.23, 0.24, 0.27, 0.9), Color(0.55, 0.55, 0.54, 0.9)], low = [_NAT, Color(0.60, 0.56, 0.48, 0.95)]},
	{name = "work vest, cap", mesh = &"outdoor_c", gear = [&"cap_outdoor"], hat = [Color(0.42, 0.44, 0.35, 1.0), Color(0.24, 0.24, 0.25, 1.0), Color(0.70, 0.62, 0.50, 0.6)], top = [Color(0.86, 0.84, 0.80, 0.25), Color(0.52, 0.53, 0.50, 0.85), Color(0.62, 0.66, 0.55, 0.8)], low = [_NAT, Color(0.60, 0.64, 0.72, 0.9)]},
	{name = "hood, mask, carrier", mesh = &"hoodie_b", gear = [&"bala", &"gear_carrier_hoodie"], kit = _KIT, vest = true, gloves = [_HANDS[0]], top = [Color(0.62, 0.62, 0.62, 0.6), Color(0.36, 0.38, 0.40, 0.9), Color(0.56, 0.55, 0.44, 0.9)], low = [_NAT], hat = [_NAT]},
	{name = "field suit, mask", mesh = &"heavy_b", vest = true, top = [Color(1, 1, 1, 0.4), Color(1.0, 0.97, 0.80, 0.9)], low = [Color(1, 1, 1, 0.5), Color(1.0, 0.96, 0.82, 0.9)], hat = [_NAT]},
	{name = "uniform jacket, cap", mesh = &"guard", female = true, top = [_NAT, Color(0.72, 0.80, 1.0, 0.6)], low = [_NAT], hat = [_NAT]},
	{name = "denim jacket, rig, headset", mesh = &"trucker", gear = [&"gear_headset_trucker", &"gear_rig_trucker"], kit = [_KIT[2], _KIT[1]], top = [Color(0.72, 0.74, 0.78, 0.5), Color(0.60, 0.60, 0.58, 0.95)], low = [Color(0.62, 0.64, 0.68, 0.5), Color(0.42, 0.42, 0.42, 0.95)]},
	{name = "sweater, carrier, cap", mesh = &"sweat_c", gear = [&"gear_carrier_sweat", &"cap_sweat"], hat = [Color(0.24, 0.24, 0.25, 1.0), Color(0.62, 0.54, 0.42, 0.9), Color(0.36, 0.40, 0.46, 1.0)], kit = _KIT, vest = true, gloves = _HANDS, top = [_NAT, Color(0.86, 0.95, 0.90, 0.9), Color(0.80, 0.90, 1.0, 0.9)], low = [_NAT, Color(1.0, 0.92, 0.78, 0.9)]},
	{name = "waistcoat", mesh = &"suit", top = [_NAT, Color(0.86, 0.88, 1.0, 0.7), Color(1.0, 0.90, 0.80, 0.5)], low = [_NAT]},
	{name = "leather jacket, rig", mesh = &"biker", female = true, gear = [&"gear_rig_biker"], kit = [_KIT[2], _KIT[3]], gloves = [_HANDS[0]], top = [_NAT, Color(0.72, 0.72, 0.74, 0.9)], low = [Color(0.70, 0.72, 0.76, 0.4), Color(0.45, 0.45, 0.46, 0.9)]},
	{name = "jacket, mask, carrier", mesh = &"jacket_b", gear = [&"bala", &"gear_carrier_jacket"], kit = [_KIT[2], _KIT[1]], vest = true, gloves = [_HANDS[0]], top = [_NAT, Color(0.66, 0.60, 0.52, 0.6)], low = [Color(0.55, 0.55, 0.57, 0.9), Color(0.72, 0.66, 0.54, 0.95)], hat = [_NAT, Color(1.0, 0.95, 0.80, 0.8)]},
	{name = "helmet, field suit", mesh = &"heavy", vest = true, top = [Color(1, 1, 1, 0.4), Color(1.0, 0.98, 0.86, 0.8)], low = [Color(1, 1, 1, 0.4), Color(1.0, 0.98, 0.86, 0.8)], hat = [_NAT]},
	{name = "sweater, headset", mesh = &"sweat", gear = [&"gear_headset_sweat"], kit = _BLACK, top = [Color(0.95, 0.90, 0.85, 0.3), Color(0.72, 0.78, 0.86, 0.95)], low = [_NAT, Color(0.90, 0.84, 0.74, 0.95)]},
]
const _TEX_OF := {&"bala": &"heavy", &"hoodie_b": &"hoodie", &"jacket_b": &"jacket", &"heavy_b": &"heavy", &"outdoor_c": &"outdoor", &"sweat_c": &"sweat", &"cap_outdoor": &"denim", &"cap_sweat": &"denim"}
## Finger bends in radians: [first joint, second, third] for the index and for the other three; the thumb as a direction
## (along the fingers, toward the palm, away from the little finger) and the bend of its two outer joints.
const HANDS := {
	&"rifle_grip": [[0.35, 0.55, 0.30], [1.05, 1.25, 0.75], [0.62, 0.62, 0.35, 0.35, 0.40]], &"handguard": [[0.65, 0.75, 0.45], [0.70, 0.85, 0.50], [0.48, 0.80, 0.42, 0.10, 0.35]], &"pistol_grip": [[0.35, 0.50, 0.30], [1.05, 1.25, 0.75], [0.80, 0.50, 0.30, 0.10, 0.10]], &"pistol_support": [[0.80, 1.05, 0.60], [0.85, 1.10, 0.65], [0.90, 0.35, 0.30, 0.05, 0.05]], &"pump": [[0.65, 0.80, 0.45], [0.70, 0.90, 0.50], [0.48, 0.80, 0.42, 0.10, 0.35]],
	&"open": [[0.05, 0.10, 0.05], [0.08, 0.14, 0.08], [0.55, 0.10, 0.85, 0.0, 0.05]], &"point": [[0.0, 0.05, 0.03], [1.1, 1.3, 0.7], [0.60, 0.70, 0.30, 0.5, 0.5]], &"relaxed": [[0.22, 0.35, 0.20], [0.32, 0.48, 0.28], [0.80, 0.35, 0.45, 0.15, 0.20]]}
static var _mats: Dictionary = {}
static var _meshes: Dictionary = {}
static var _shader: Shader
static func mesh(id: StringName) -> ArrayMesh:
	if not _meshes.has(id): _meshes[id] = load(BodyRig.DIR + id + ".res")
	return _meshes[id]
static func material(id: StringName, part: String) -> Material:
	id = &"kit" if String(id).begins_with("gear_") else _TEX_OF.get(id, id); var k := "%s_%s" % [id, part]
	if _mats.has(k): return _mats[k]
	var s := ShaderMaterial.new()
	if part == "hair": s.shader = load("res://ai/body/hair.gdshader"); s.set_shader_parameter(&"albedo_map", load(TEX + k + "_c.webp"))
	else:
		if _shader == null: _shader = load("res://ai/body/character.gdshader")
		s.shader = _shader; var t := "equipment" if part == "gear" and id != &"kit" else part
		for q: Array in [["albedo_map", "c"], ["normal_map", "n"], ["mask_map", "m"]]: s.set_shader_parameter(q[0], load("%s%s_%s_%s.webp" % [TEX, id, t, q[1]]))
		s.set_shader_parameter(&"cloth_detail", load(TEX + "detail_cloth.webp")); s.set_shader_parameter(&"skin_detail", load(TEX + "detail_skin.webp")); s.set_shader_parameter(&"is_head", part == "head")
		if id == &"kit": s.set_shader_parameter(&"cloth_scale", 60.0); s.set_shader_parameter(&"cloth_strength", 0.25)
		if part == "head": s.set_shader_parameter(&"cloth_scale", 20.0); s.set_shader_parameter(&"cloth_strength", 0.35)
	_mats[k] = s; return s
## Puts meshes, materials and tints on a body and returns the height factor.
static func dress(s: Skeleton3D, look: int, rng: RandomNumberGenerator, out: Array[MeshInstance3D]) -> float:
	var L := LOOKS[look]; var m := mesh(L.mesh); var skin := BodyRig.fit(s, m.get_meta(&"joints"), &"f" if L.get("female", false) else &"m"); var use: Array[StringName] = [L.mesh]; var hide: Array = L.get("hide", []); use.append_array(L.get("gear", []))
	var J: PackedVector3Array = m.get_meta(&"joints"); s.motion_scale = (J[32].y - J[34].y) / 0.793                # leg length against the recorded skeleton
	while out.size() < use.size(): var n := MeshInstance3D.new(); s.add_child(n); n.skeleton = NodePath(".."); out.append(n)
	var top := _pick(L.get("top", [_NAT]), rng); var low := _pick(L.get("low", [_NAT]), rng); var hat := _pick(L.get("hat", [_NAT]), rng); var kit := _pick(L.get("kit", _BLACK), rng); var bare := Color(0, 0, 0, 0); var hands: Color = _pick(L.gloves, rng) if L.has("gloves") else bare
	for i in out.size():
		var n := out[i]; n.visible = i < use.size()
		if not n.visible: n.mesh = null; continue
		var a := mesh(use[i]); n.mesh = a; n.skin = skin; var g := String(use[i]).begins_with("gear_"); n.set_instance_shader_parameter(&"tint_a", kit if g else top); n.set_instance_shader_parameter(&"tint_b", low); n.set_instance_shader_parameter(&"hat", hat); n.set_instance_shader_parameter(&"glove", hands if i == 0 else bare)
		for k in a.get_surface_count(): var part := a.surface_get_name(k); n.set_surface_override_material(k, _nothing() if part in hide else material(use[i], part))
	var h: Array = L.get("tall", [0.972, 1.03]); return rng.randf_range(h[0], h[1])
static func _pick(a: Array, rng: RandomNumberGenerator) -> Color: return a[rng.randi() % a.size()]
static var _none: ShaderMaterial
static func _nothing() -> Material:
	if _none == null: _none = ShaderMaterial.new(); _none.shader = Shader.new(); _none.shader.code = "shader_type spatial; render_mode unshaded, shadows_disabled; void vertex(){ POSITION = vec4(2.0,2.0,2.0,1.0); } void fragment(){ discard; }"
	return _none
## Fingers never animate, so they are bent once per weapon and once when an action needs a free hand.
static func fingers(s: Skeleton3D, pose: RefCounted, weapon: Node3D) -> void:
	var pist: bool = pose.pistol; bend(s, pose, 0, weapon.get_meta(&"hand_pose_l", &"pistol_support" if pist else &"handguard")); bend(s, pose, 1, weapon.get_meta(&"hand_pose_r", &"pistol_grip" if pist else &"rifle_grip"))
static func free_hands(s: Skeleton3D, pose: RefCounted, weapon: Node3D, what: StringName) -> void:
	fingers(s, pose, weapon)
	match what:
		&"signal": bend(s, pose, 0, &"point")
		&"stunned", &"open_door": bend(s, pose, 0, &"relaxed")
		&"surrender_idle": bend(s, pose, 0, &"open"); bend(s, pose, 1, &"open")
static func bend(s: Skeleton3D, pose: RefCounted, q: int, shape: StringName) -> void:
	var b: int = BodyRig.SIDE[q]; var h: Array = HANDS.get(shape, HANDS[&"rifle_grip" if q == 1 else &"handguard"]); var O: PackedVector3Array = pose.O; var across := (O[b + BodyRig.PINKY] - O[b + BodyRig.INDEX]).normalized(); var d := O[b + BodyRig.MIDDLE].normalized(); var palm := d.cross(across)
	if palm.y > 0.0: palm = -palm
	var ax := d.cross(palm).normalized()                         # turning around it closes the hand
	for f in range(1, 5):
		for j in 3: var a: float = h[0][j] if f == 1 else h[1][j] * (1.0 + (f - 2) * 0.06); s.set_bone_pose_rotation(b + BodyRig.THUMB + f * 3 + j, Quaternion(ax, a))
	var t := b + BodyRig.THUMB; var T: Array = h[2]; var rest := O[t + 1].normalized(); var want := (d * float(T[0]) + palm * float(T[1]) - across * float(T[2])).normalized(); var q1 := Quaternion.IDENTITY.slerp(Quaternion(rest, want), 0.85); s.set_bone_pose_rotation(t, q1)
	var tip := O[t + 2].normalized(); var fold := tip.cross(q1.inverse() * (palm * 0.4 + across * 0.8 + d * 0.3)).normalized(); s.set_bone_pose_rotation(t + 1, Quaternion(fold, float(T[3]))); s.set_bone_pose_rotation(t + 2, Quaternion(fold, float(T[4])))
