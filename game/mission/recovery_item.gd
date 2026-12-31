extends MissionItem
## The further things a recovery mission may send the player for. The document case and the data drive come from interact/.
const PROMPTS := {"sample_box": &"PROMPT_TAKE_SAMPLES", "ledger": &"PROMPT_TAKE_LEDGER", "key_module": &"PROMPT_TAKE_KEY"}
var what := "sample_box"

func _build() -> void:
	focus.hold_seconds = hold_seconds; focus.prompt_key = PROMPTS[what]; var k := MeshKit.new()
	match what:
		"sample_box": _samples(k); _volume(Vector3(0, 0.14, 0), Vector3(0.46, 0.38, 0.38))
		"ledger": _ledger(k); _volume(Vector3(0, 0.05, 0), Vector3(0.44, 0.20, 0.36))
		"key_module": _key(k); _volume(Vector3(0, 0.05, 0), Vector3(0.30, 0.20, 0.24))
	_show(k.build()); rotation.y += deg_to_rad(-14.0)

func _samples(k: MeshKit) -> void:      # insulated transport box for tissue samples
	var white := Hardware.get_mat(&"enamel"); var grey := Hardware.get_mat(&"grey_plastic"); var red := Hardware.get_mat(&"red_plastic")
	k.use(white).box(Vector3(0, 0.088, 0), Vector3(0.330, 0.168, 0.230), 0.014, 3); k.box(Vector3(0, 0.205, 0), Vector3(0.342, 0.050, 0.242), 0.014, 3)
	k.use(Hardware.get_mat(&"rubber")).box(Vector3(0, 0.1765, 0), Vector3(0.326, 0.009, 0.226), 0.002); k.use(red).box(Vector3(0, 0.060, 0), Vector3(0.3315, 0.022, 0.2315), 0.0135, 3)
	for x: float in [-0.1, 0.1]:
		k.use(grey).box(Vector3(x, 0.176, 0.1195), Vector3(0.034, 0.066, 0.010), 0.004, 2); k.use(Hardware.get_mat(&"steel")).rod(Vector3(x - 0.017, 0.205, 0.127), Vector3(x + 0.017, 0.205, 0.127), 0.0032, 12)
		for z: float in [-0.075, 0.075]: k.use(Hardware.get_mat(&"rubber")).rod(Vector3(x * 1.25, 0.0, z), Vector3(x * 1.25, 0.008, z), 0.012, 16)
	var p := PackedVector3Array()
	for i in 13: var a := PI * i / 12.0; p.append(Vector3(-cos(a) * 0.085, 0.226 + pow(sin(a), 0.45) * 0.036, 0))
	k.use(grey).sweep(p, 0.0095, 0.0070, Vector3.BACK, 12); k.use(Hardware.get_mat(&"paper")).box(Vector3(0.0, 0.118, 0.1155), Vector3(0.112, 0.058, 0.0008), 0.0002)
	k.use(red).box(Vector3(-0.042, 0.128, 0.1162), Vector3(0.018, 0.018, 0.0006), 0.0002); k.use(Hardware.get_mat(&"black_plastic"))
	for i in 4: k.box(Vector3(0.014 - 0.012 * float(i == 3), 0.136 - i * 0.0115, 0.1162), Vector3(0.066 - 0.024 * float(i == 3), 0.0024, 0.0004), 0.0001)
	k.box(Vector3(0.118, 0.205, 0.1225), Vector3(0.052, 0.024, 0.004), 0.0015, 2); k.use(Hardware.get_mat(&"lamp_green")).box(Vector3(0.136, 0.205, 0.1250), Vector3(0.004, 0.004, 0.001), 0.0004)      # thermometer: still cold

func _ledger(k: MeshKit) -> void:       # bound register: cloth covers, paper block, brass corners, elastic band
	var cloth := Hardware.get_mat(&"cloth_olive"); var s := Vector2(0.300, 0.215)
	k.use(Hardware.get_mat(&"paper")).box(Vector3(0.004, 0.0255, 0), Vector3(s.x - 0.018, 0.040, s.y - 0.014), 0.0015)
	k.use(cloth).box(Vector3(0, 0.0030, 0), Vector3(s.x, 0.005, s.y), 0.0016, 2); k.box(Vector3(0, 0.0485, 0), Vector3(s.x, 0.005, s.y), 0.0016, 2); k.use(Hardware.get_mat(&"black_plastic")).box(Vector3(-s.x * 0.5 + 0.004, 0.0258, 0), Vector3(0.011, 0.0505, s.y), 0.005, 3)
	for z: float in [-0.066, -0.022, 0.022, 0.066]: k.box(Vector3(-s.x * 0.5 - 0.001, 0.0258, z), Vector3(0.005, 0.0515, 0.006), 0.002, 2)      # raised bands on the spine
	k.use(Hardware.get_mat(&"brass"))
	for z: float in [-1.0, 1.0]:
		for y: float in [0.0008, 0.0507]: k.box(Vector3(s.x * 0.5 - 0.012, y, z * (s.y * 0.5 - 0.012)), Vector3(0.026, 0.0014, 0.026), 0.0005)
	k.use(Hardware.get_mat(&"red_plastic")).box(Vector3(s.x * 0.5 - 0.052, 0.0259, 0), Vector3(0.007, 0.0525, s.y + 0.0022), 0.0008); k.box(Vector3(0.022, 0.004, s.y * 0.5 + 0.020), Vector3(0.006, 0.0006, 0.050), 0.0002)      # band and page marker
	k.use(Hardware.get_mat(&"paper")).box(Vector3(-0.022, 0.0513, -0.020), Vector3(0.096, 0.0006, 0.060), 0.0002); k.use(Hardware.get_mat(&"dark"))
	for i in 3: k.box(Vector3(-0.022, 0.0517, -0.036 + i * 0.015), Vector3(0.074 - 0.022 * float(i == 2), 0.0003, 0.0018), 0.0001)

func _key(k: MeshKit) -> void:          # signing module: finned metal block with a lamp, a seal and a wrist cable
	k.use(Hardware.get_mat(&"steel_dark")).box(Vector3(0, 0.020, 0), Vector3(0.150, 0.034, 0.096), 0.004, 2); k.use(Hardware.get_mat(&"alu"))
	for i in 11: k.box(Vector3(-0.060 + i * 0.012, 0.0415, 0.004), Vector3(0.0034, 0.011, 0.078), 0.0009)
	for x: float in [-1.0, 1.0]: k.box(Vector3(x * 0.0755, 0.020, 0), Vector3(0.004, 0.038, 0.100), 0.0016, 2)
	k.use(Hardware.get_mat(&"black_plastic")).box(Vector3(-0.030, 0.021, 0.0485), Vector3(0.052, 0.018, 0.003), 0.001, 2); k.use(Hardware.get_mat(&"brass"))
	for i in 8: k.box(Vector3(-0.0510 + i * 0.006, 0.021, 0.0502), Vector3(0.0026, 0.010, 0.0006), 0.0002)
	k.use(Hardware.get_mat(&"lamp_green")).box(Vector3(0.030, 0.025, 0.0484), Vector3(0.006, 0.0036, 0.0012), 0.0004); k.use(Hardware.get_mat(&"red_plastic")).box(Vector3(0.056, 0.026, 0.0486), Vector3(0.018, 0.022, 0.0010), 0.0003)
	k.use(Hardware.get_mat(&"rubber"))
	for x: float in [-0.055, 0.055]:
		for z: float in [-0.034, 0.034]: k.rod(Vector3(x, 0, z), Vector3(x, 0.004, z), 0.007, 14)
	var p := PackedVector3Array()
	for i in 25: var a := TAU * i / 24.0; p.append(Vector3(0.112 - cos(a) * 0.036, 0.0035, -0.010 + sin(a) * 0.044))
	k.sweep(p, 0.0022, 0.0022, Vector3.UP, 8)
