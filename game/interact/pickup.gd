class_name Pickup
extends Takeable
## Supplies: ammunition, a field dressing or one more utility device. Refuses to be wasted when nothing is missing.
@export_enum("ammo", "medical", "utility") var kind: String = "ammo"
@export var magazines := 1.5                      ## ammunition for each carried weapon, in magazines
@export var health := 45.0
func _build() -> void:
	focus.hold_seconds = 0.35 if kind != "medical" else 1.4; focus.prompt_key = {"ammo": &"PROMPT_TAKE_AMMO", "medical": &"PROMPT_USE_DRESSING", "utility": &"PROMPT_TAKE_UTILITY"}[kind]
	var k := MeshKit.new()
	match kind:
		"ammo": _box(k); _volume(Vector3(0, 0.10, 0), Vector3(0.40, 0.28, 0.28))
		"medical": _dressing(k); _volume(Vector3(0, 0.07, 0), Vector3(0.36, 0.22, 0.30))
		"utility": _canister(k); _volume(Vector3(0, 0.08, 0), Vector3(0.26, 0.26, 0.26))
	_show(k.build())

func _apply(by: Node) -> bool:
	if by == null: return false
	var rig: Object = by.get(&"weapons")
	match kind:
		"ammo":
			if rig == null: return false
			var given := false
			for slot in [1, 2]:
				var data := _weapon(rig, slot)
				if data: rig.call(&"add_ammo", slot, maxi(ceili(data.magazine * magazines), 1)); given = true
			if not given: return false
			AudioDirector.play(&"pickup", global_position)
		"medical":
			var now: float = by.get(&"health"); var most: float = by.get(&"max_health")
			if now >= most - 0.5: _refuse(); return false
			if by.has_method(&"heal"): by.call(&"heal", health)
			else: by.set(&"health", minf(now + health, most))
			AudioDirector.play(&"dressing_wrap", global_position)
		"utility":
			if rig == null or StringName(rig.get(&"utility_id")) == &"": _refuse(); return false
			if rig.has_method(&"add_utility"): rig.call(&"add_utility", 1)
			else: rig.set(&"utility_count", int(rig.get(&"utility_count")) + 1); Events.utility_changed.emit(rig.get(&"utility_id"), rig.get(&"utility_count"))
			AudioDirector.play(&"pickup", global_position)
	Events.noise.emit(global_position, 3.0, &"object", by); return true
func _refuse() -> void: AudioDirector.play_ui(&"ui_error")
static func _weapon(rig: Object, slot: int) -> WeaponData:
	if rig.has_method(&"weapon_in"): return rig.call(&"weapon_in", slot)
	var slots: Variant = rig.get(&"slots")
	if slots is Array and slots.size() >= slot and slots[slot - 1] != null: return slots[slot - 1].get(&"data")
	var c: WeaponData = rig.get(&"current"); return c if c and c.slot == slot else null

func _box(k: MeshKit) -> void:        # steel ammunition box, lid slightly wider than the body
	k.use(Hardware.get_mat(&"olive_paint")).box(Vector3(0, 0.077, 0), Vector3(0.290, 0.154, 0.142), 0.005, 2); k.box(Vector3(0, 0.166, 0), Vector3(0.302, 0.024, 0.153), 0.005, 2)
	for x: float in [-0.095, 0.095]: k.box(Vector3(x, 0.077, 0.0718), Vector3(0.012, 0.128, 0.003), 0.0014, 2)
	k.box(Vector3(0, 0.077, 0.0718), Vector3(0.012, 0.128, 0.003), 0.0014, 2)
	k.use(Hardware.get_mat(&"steel_worn")).box(Vector3(0.156, 0.140, 0), Vector3(0.007, 0.062, 0.052), 0.002, 2); k.rod(Vector3(0.158, 0.112, -0.032), Vector3(0.158, 0.112, 0.032), 0.0035, 10); k.rod(Vector3(-0.153, 0.156, -0.066), Vector3(-0.153, 0.156, 0.066), 0.0045, 12)
	var p := PackedVector3Array()
	for i in 13: var a := PI * i / 12.0; p.append(Vector3(-cos(a) * 0.058, 0.179 + pow(sin(a), 0.5) * 0.012, 0))
	k.sweep(p, 0.0060, 0.0035, Vector3.BACK, 10); k.use(Hardware.get_mat(&"paper")).box(Vector3(0.048, 0.090, 0.0716), Vector3(0.066, 0.040, 0.0008), 0.0002); k.use(Hardware.get_mat(&"black_plastic"))
	for i in 3: k.box(Vector3(0.048 - 0.008 * float(i == 2), 0.101 - i * 0.010, 0.0722), Vector3(0.052 - 0.016 * float(i == 2), 0.0036 if i == 0 else 0.0016, 0.0003), 0.0001)
func _dressing(k: MeshKit) -> void:   # soft pouch with a white cross and a rolled bandage beside it
	k.use(Hardware.get_mat(&"cloth_olive")).box(Vector3(0, 0.038, 0), Vector3(0.200, 0.074, 0.140), 0.024, 3); k.box(Vector3(0, 0.071, 0.008), Vector3(0.196, 0.014, 0.136), 0.0065, 2); k.use(Hardware.get_mat(&"white_plastic"))
	for c: Vector3 in [Vector3(0.052, 0, 0.016), Vector3(0.016, 0, 0.052)]: k.box(Vector3(0, 0.0786, 0.008), Vector3(c.x, 0.0014, c.z), 0.0005)
	k.use(Hardware.get_mat(&"grey_plastic")).box(Vector3(0, 0.050, 0.0745), Vector3(0.030, 0.022, 0.008), 0.003, 2)
	for x: float in [-0.074, 0.074]: k.use(Hardware.get_mat(&"rubber")).box(Vector3(x, 0.0395, 0), Vector3(0.018, 0.0785, 0.1445), 0.0045, 2)
	k.use(Hardware.get_mat(&"bandage")).rod(Vector3(0.118, 0.022, -0.036), Vector3(0.142, 0.022, 0.030), 0.022, 24, 0.003); k.use(Hardware.get_mat(&"paper")).rod(Vector3(0.1176, 0.022, -0.0371), Vector3(0.1424, 0.022, 0.0311), 0.0060, 14)
func _canister(k: MeshKit) -> void:   # training-size flash device: perforated body, fuse head, lever and ring
	var up := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO); k.use(Hardware.get_mat(&"steel_dark")).lathe(up, PackedVector2Array([Vector2(0, 0), Vector2(0.020, 0), Vector2(0.022, 0.002), Vector2(0.022, 0.012), Vector2(0.018, 0.014), Vector2(0.018, 0.092), Vector2(0.022, 0.094), Vector2(0.022, 0.104), Vector2(0.020, 0.106), Vector2(0.011, 0.107), Vector2(0.011, 0.124), Vector2(0, 0.124)]), 32)
	k.use(Hardware.get_mat(&"dark"))
	for r in 3:
		for i in 6: var a := TAU * (i + 0.5 * (r % 2)) / 6.0; var o := Vector3(cos(a), 0, sin(a)); k.rod(o * 0.0165 + Vector3.UP * (0.030 + r * 0.023), o * 0.0184 + Vector3.UP * (0.030 + r * 0.023), 0.0056, 12, 0.0002)
	k.use(Hardware.get_mat(&"steel")).box(Vector3(0.004, 0.126, 0), Vector3(0.030, 0.006, 0.014), 0.0015, 2); var p := PackedVector3Array([Vector3(0.018, 0.127, 0), Vector3(0.026, 0.120, 0), Vector3(0.0285, 0.100, 0), Vector3(0.0285, 0.040, 0)]); k.sweep(p, 0.0060, 0.0011, Vector3.BACK, 10); var ring := PackedVector3Array()
	for i in 25: var a := TAU * i / 24.0; ring.append(Vector3(-0.014 - 0.0, 0.117 + sin(a) * 0.0125 - 0.010, cos(a) * 0.0125 + 0.012))
	k.sweep(ring, 0.0011, 0.0011, Vector3.RIGHT, 8); k.use(Hardware.get_mat(&"red_plastic")).lathe(up, PackedVector2Array([Vector2(0.0182, 0.0165), Vector2(0.0182, 0.0205)]), 32)
