class_name LightSwitch
extends Node3D
## Wall switch. Origin on the wall surface, +Z out of the wall. Several switches may control the same room;
## RoomVolume.lights_on is the common truth.
@export var lights: Array[Light3D] = []
@export var emissive: Array[GeometryInstance3D] = []     ## lamp bodies whose glowing materials follow the lights
@export var room: RoomVolume
@export_range(1, 3) var gangs := 1
@export var fluorescent := false                          ## tubes stutter before they burn steadily
@export var start_on := true
@export_enum("white_plastic", "steel") var finish: String = "white_plastic"
signal toggled(on: bool, by: Node)
var _on := true
var _energy: Array[float] = []
var _rockers: Array[MeshInstance3D] = []
var _tilt := 1.0
var _strike := PackedFloat32Array()
var _time := 0.0
var _focus := Interactable.new()

func _ready() -> void:
	for l in lights:                      # another switch of the room may have turned the lamp down already
		if l and not l.has_meta(&"full"): l.set_meta(&"full", l.light_energy)
		_energy.append(l.get_meta(&"full") if l else 0.0)
	_model(); _focus.name = "Focus"; var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(0.20, 0.24, 0.16); cs.shape = b; cs.position.z = 0.05; _focus.add_child(cs); add_child(_focus); _focus.used.connect(func(by: Node) -> void: toggle(by))
	Events.light_switched.connect(_on_switched); set_process(false); _on = start_on
	if room and not room.lights_on: _on = false
	_apply(1.0 if _on else 0.0); _hum(_on); _tilt = 1.0 if _on else -1.0; _pose(); _prompt()
	if room: room.lights_on = _on

func is_on() -> bool: return _on
func toggle(by: Node = null) -> void: set_on(not _on, by)
func set_on(on: bool, by: Node = null) -> void:
	if on == _on: return
	AudioDirector.play(&"switch_on" if on else &"switch_off", global_position); Events.noise.emit(global_position, 3.0, &"object", by)
	if room: room.lights_on = on
	_change(on, true); toggled.emit(on, by); Events.light_switched.emit(room.room_id if room else &"", on, by)
func _on_switched(room_id: StringName, on: bool, _by: Node) -> void:
	if room and room.room_id == room_id and on != _on: _change(on, false)

func _change(on: bool, lead: bool) -> void:
	_on = on; _prompt(); _hum(on); _time = 0.0; _strike.clear()
	if lead and on and fluorescent:       # times at which the tube flips between dark and lit
		var t := 0.05
		for i in 3 + randi() % 3: _strike.append(t); t += randf_range(0.03, 0.09) if i % 2 == 0 else randf_range(0.06, 0.28)
	elif lead: _apply(1.0 if on else 0.0)
	set_process(true)
func _process(delta: float) -> void:
	_time += delta; _tilt = move_toward(_tilt, 1.0 if _on else -1.0, delta * 22.0); _pose()
	if not _strike.is_empty():
		var n := 0
		for t in _strike: n += int(_time >= t)
		if n >= _strike.size(): _strike.clear(); _apply(1.0)
		else: _apply(0.0 if n % 2 == 0 or Settings.get_value(&"access/reduced_flash") else 0.45)
	elif is_equal_approx(_tilt, 1.0 if _on else -1.0): set_process(false)

func _hum(on: bool) -> void:
	for l in lights: if l: AudioDirector.lamp_hum(l.global_position, on)
func _apply(f: float) -> void:
	for i in lights.size():
		var l := lights[i]
		if l: l.visible = f > 0.0; l.light_energy = _energy[i] * f
	for g in emissive:
		var m := g as MeshInstance3D
		if m == null or m.mesh == null: continue
		for s in m.mesh.get_surface_count():
			var live: Material = m.get_meta(&"lit_%d" % s) if m.has_meta(&"lit_%d" % s) else m.get_active_material(s)
			if not _glows(live): continue
			m.set_meta(&"lit_%d" % s, live); m.set_surface_override_material(s, live if f > 0.5 else _unlit(live))
static func _glows(m: Material) -> bool:
	if m is BaseMaterial3D: return (m as BaseMaterial3D).emission_enabled
	return m is ShaderMaterial and (m as ShaderMaterial).get_shader_parameter(&"emission_energy") != null
static func _unlit(m: Material) -> Material:
	if not m.has_meta(&"unlit_copy"):          # kept on the material itself, so it disappears together with the map
		var d: Material = m.duplicate()
		if d is BaseMaterial3D: (d as BaseMaterial3D).emission_enabled = false
		else: (d as ShaderMaterial).set_shader_parameter(&"emission_energy", 0.0)
		m.set_meta(&"unlit_copy", d)
	return m.get_meta(&"unlit_copy")
func _prompt() -> void: _focus.prompt_key = &"PROMPT_LIGHT_OFF" if _on else &"PROMPT_LIGHT_ON"

func _model() -> void:
	var m := Hardware.get_mat(StringName(finish)); var w := 0.072 + (gangs - 1) * 0.046; var k := MeshKit.new(); k.use(m); k.plate(MeshKit.round_rect(Vector2.ZERO, Vector2(w, 0.118), 0.006), 0.0, 0.0065, 0.0022)
	k.use(Hardware.get_mat(&"dark"))
	for i in gangs: k.box(Vector3((i - (gangs - 1) * 0.5) * 0.046, 0, 0.0064), Vector3(0.0365, 0.0675, 0.0008), 0.0002)
	MeshKit.instance(k.build(), self, Transform3D.IDENTITY, false, 14.0); var r := MeshKit.new(); r.use(m).box(Vector3(0, 0, 0.0022), Vector3(0.0345, 0.0655, 0.0068), 0.0016, 2); r.use(Hardware.get_mat(&"lamp_red")).box(Vector3(0, -0.026, 0.0057), Vector3(0.0055, 0.0018, 0.0004), 0.0001); var mesh := r.build()
	for i in gangs: _rockers.append(MeshKit.instance(mesh, self, Transform3D(Basis.IDENTITY, Vector3((i - (gangs - 1) * 0.5) * 0.046, 0, 0.0062)), false, 14.0))
func _pose() -> void:
	for r in _rockers: r.rotation.x = deg_to_rad(-3.6) * _tilt
