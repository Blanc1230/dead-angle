class_name MissionItem
extends Takeable
## Objective of the recovery mission. Origin at its base, so it stands on a floor or a table.
@export_enum("document_case", "data_drive") var kind: String = "document_case"
@export var hold_seconds := 1.0
func _build() -> void:
	focus.hold_seconds = hold_seconds; focus.prompt_key = &"PROMPT_TAKE_CASE" if kind == "document_case" else &"PROMPT_TAKE_DRIVE"
	var k := MeshKit.new()
	if kind == "document_case": _case(k); _volume(Vector3(0, 0.12, 0), Vector3(0.52, 0.32, 0.42))
	else: _drive(k); _volume(Vector3(0, 0.05, 0), Vector3(0.26, 0.18, 0.22))
	_show(k.build()); rotation.y += deg_to_rad(17.0)
func _apply(by: Node) -> bool: AudioDirector.play(&"pickup", global_position); Events.noise.emit(global_position, 4.0, &"object", by); return true

func _case(k: MeshKit) -> void:
	var s := Vector3(0.42, 0.105, 0.31); k.use(Hardware.get_mat(&"alu"))
	k.box(Vector3(0, 0.050, 0), Vector3(s.x, 0.062, s.z), 0.008, 3); k.box(Vector3(0, 0.098, 0), Vector3(s.x, 0.030, s.z), 0.008, 3)
	for z: float in [-0.10, -0.035, 0.035, 0.10]: k.box(Vector3(0, 0.1132, z), Vector3(s.x - 0.06, 0.004, 0.012), 0.0019, 2)      # pressed ribs
	k.use(Hardware.get_mat(&"rubber")).box(Vector3(0, 0.0822, 0), Vector3(s.x - 0.004, 0.003, s.z - 0.004), 0.001)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]: k.use(Hardware.get_mat(&"grey_plastic")).box(Vector3(x * (s.x * 0.5 - 0.010), 0.0645, z * (s.z * 0.5 - 0.010)), Vector3(0.026, 0.094, 0.026), 0.007, 2); k.use(Hardware.get_mat(&"rubber")).rod(Vector3(x * 0.17, 0.0, z * 0.12), Vector3(x * 0.17, 0.020, z * 0.12), 0.012, 14)
	for x: float in [-0.135, 0.135]:       # latches with keyholes
		k.use(Hardware.get_mat(&"steel")).box(Vector3(x, 0.084, s.z * 0.5 + 0.003), Vector3(0.044, 0.044, 0.007), 0.002, 2); k.box(Vector3(x, 0.076, s.z * 0.5 + 0.0085), Vector3(0.032, 0.030, 0.005), 0.0018, 2); k.use(Hardware.get_mat(&"dark")).box(Vector3(x, 0.079, s.z * 0.5 + 0.0112), Vector3(0.0022, 0.0080, 0.0006), 0.0002)
		k.use(Hardware.get_mat(&"steel")).rod(Vector3(x - 0.02, 0.083, -s.z * 0.5 - 0.004), Vector3(x + 0.02, 0.083, -s.z * 0.5 - 0.004), 0.0045, 12)
	var p := PackedVector3Array(); var z0 := s.z * 0.5
	for i in 13: var a := PI * i / 12.0; p.append(Vector3(-cos(a) * 0.062, 0.057 + 0.0, z0 + 0.006 + pow(sin(a), 0.55) * 0.036))
	k.use(Hardware.get_mat(&"black_plastic")).sweep(p, 0.0075, 0.0090, Vector3.UP, 12)
	for x: float in [-0.062, 0.062]: k.use(Hardware.get_mat(&"steel")).box(Vector3(x, 0.057, z0 + 0.004), Vector3(0.020, 0.022, 0.010), 0.003, 2)
	k.use(Hardware.get_mat(&"red_plastic")).box(Vector3(0.0, 0.0945, z0 + 0.0006), Vector3(0.036, 0.020, 0.0012), 0.0005); k.box(Vector3(0.0, 0.0715, z0 + 0.0008), Vector3(0.007, 0.030, 0.0014), 0.0005)      # paper seal over the joint
	k.use(Hardware.get_mat(&"paper")).box(Vector3(0.095, 0.1156, 0.066), Vector3(0.115, 0.0008, 0.040), 0.0002); k.use(Hardware.get_mat(&"black_plastic"))
	for i in 4: k.box(Vector3(0.095 - 0.016 * float(i == 3), 0.1161, 0.054 + i * 0.008), Vector3(0.098 - 0.032 * float(i == 3), 0.0003, 0.0018), 0.0001)
func _drive(k: MeshKit) -> void:
	k.use(Hardware.get_mat(&"alu")).box(Vector3(0, 0.014, 0), Vector3(0.084, 0.020, 0.128), 0.003, 2); k.use(Hardware.get_mat(&"cloth_olive"))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]: k.box(Vector3(x * 0.036, 0.014, z * 0.058), Vector3(0.022, 0.028, 0.022), 0.006, 3)
		k.box(Vector3(x * 0.0425, 0.014, 0), Vector3(0.006, 0.018, 0.10), 0.0025, 2)
	k.use(Hardware.get_mat(&"steel"))
	for i in 7: k.box(Vector3(0, 0.0244, -0.030 + i * 0.010), Vector3(0.052, 0.0012, 0.0042), 0.0005)
	k.use(Hardware.get_mat(&"dark")).box(Vector3(0, 0.014, 0.0642), Vector3(0.012, 0.005, 0.001), 0.0004); k.use(Hardware.get_mat(&"lamp_green")).box(Vector3(0.022, 0.0168, 0.0643), Vector3(0.003, 0.002, 0.0008), 0.0003); k.use(Hardware.get_mat(&"red_plastic")).box(Vector3(0, 0.0246, 0.044), Vector3(0.040, 0.0006, 0.010), 0.0002)
