class_name AIDebug
extends Node3D
## Overlay for --ai-debug: what each opponent sees, believes and intends. Reads the minds, changes nothing.
## Bars standing on the floor are the probability map of the most agitated opponent (yellow outline).
const TONES := {&"idle": Color(0.55, 0.6, 0.55), &"routine": Color(0.55, 0.65, 0.55), &"returning": Color(0.5, 0.65, 0.7), &"suspicious": Color(0.95, 0.85, 0.35), &"investigating": Color(0.95, 0.7, 0.25), &"alert": Color(0.95, 0.55, 0.2), &"searching": Color(0.9, 0.5, 0.3), &"engaging": Color(0.95, 0.25, 0.2), &"repositioning": Color(0.95, 0.3, 0.6), &"taking_cover": Color(0.55, 0.45, 0.95), &"retreating": Color(0.35, 0.55, 0.95), &"recovering": Color(0.35, 0.75, 0.95), &"stunned": Color.WHITE, &"dead": Color(0.3, 0.3, 0.3)}
var _mesh := ImmediateMesh.new()
var _labels := {}
var _text: Label
var _any := false
var _canvas: CanvasLayer

func _ready() -> void:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.no_depth_test = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var i := MeshInstance3D.new(); i.mesh = _mesh; i.material_override = m; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; i.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; i.extra_cull_margin = 1000.0; add_child(i)
	_canvas = CanvasLayer.new(); _canvas.layer = 90; add_child(_canvas); _text = Label.new(); _text.position = Vector2(16, 200); _text.add_theme_font_size_override(&"font_size", 15); _text.add_theme_constant_override(&"outline_size", 5); _text.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.8)); _canvas.add_child(_text)

func _process(_dt: float) -> void:
	var d := AIDirector.current
	_mesh.clear_surfaces(); _any = false
	if d == null or d.world == null: return
	_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	var hot: Enemy = null
	for e in d.enemies:
		if e.alive and (hot == null or e.brain.urgency() * 10.0 + e.mind.confidence > hot.brain.urgency() * 10.0 + hot.mind.confidence): hot = e
	for e in d.enemies: _person(e, e == hot)
	if hot and not hot.brain.calm(): _belief(d.world, hot)
	for i in d.world.doors.size():
		if d.world.door_count[i] > 0: _ring(d.world.door_pos[i] + Vector3.UP * 2.0, 0.3, Color(1, 1, 1, 0.8))
	if not _any: _line(Vector3.ZERO, Vector3.UP * 0.001, Color.TRANSPARENT)
	_mesh.surface_end(); _summary(d)
	for e: Variant in _labels.keys():
		if not is_instance_valid(e): _labels[e].queue_free(); _labels.erase(e)

func _person(e: Enemy, hot: bool) -> void:
	var c: Color = TONES.get(e.state, Color.WHITE); var p := e.global_position
	if not _labels.has(e):       # drawn on the canvas: text in the world would be smeared by temporal antialiasing
		var l := Label.new(); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_font_size_override(&"font_size", 14); l.add_theme_constant_override(&"outline_size", 6); l.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.85)); _canvas.add_child(l); _labels[e] = l
	var label: Label = _labels[e]; var cam := get_viewport().get_camera_3d(); var top := p + Vector3.UP * (2.1 if e.alive else 0.5); label.modulate = c.lightened(0.25)
	label.visible = cam != null and not cam.is_position_behind(top)
	if label.visible: label.position = cam.unproject_position(top) - Vector2(label.size.x * 0.5, label.size.y)
	if not e.alive: label.text = "dead"; return
	label.text = "%s\n%s%s\nsees %.0f%%  belief %.0f%%  hp %.0f  %d" % [tr(StringName("AI_WHO_" + String(e.who.id).to_upper())), tr(StringName("AI_STATE_" + String(e.state).to_upper())), (" / " + e.brain.log_line) if e.brain.log_line and not e.brain.calm() else "", e.senses.awareness * 100.0, e.mind.confidence * 100.0, e.health, e.gun.ammo]
	_ring(p + Vector3.UP * 0.05, 0.32, c)
	var eye := e.eye_position(); var yaw := atan2(-e.look_dir.x, -e.look_dir.z)
	for a: float in [-22.0, 22.0]: _line(eye, eye + Vector3(-sin(yaw + deg_to_rad(a)), 0, -cos(yaw + deg_to_rad(a))) * 3.0, Color(c, 0.5))
	for a: float in [-60.0, 60.0]: _line(eye, eye + Vector3(-sin(yaw + deg_to_rad(a)), 0, -cos(yaw + deg_to_rad(a))) * 1.4, Color(c, 0.25))
	if e.gun.raised: _line(e.muzzle(), e.muzzle() + e.gun.aim_dir * 7.0, Color(1, 0.15, 0.1, 0.8 if e.gun.firing else 0.35))
	if e.nav.moving():
		var q := p
		for i in range(e.nav.at, e.nav.path.size()): _line(q + Vector3.UP * 0.12, e.nav.path[i] + Vector3.UP * 0.12, Color(c, 0.9)); q = e.nav.path[i]
		_ring(q + Vector3.UP * 0.12, 0.15, c)
	if e.mind.confidence > 0.03:
		var b := Color(1, 0.9, 0.3, 0.9) if hot else Color(c, 0.45)
		_ring(e.mind.pos + Vector3.UP * 0.08, maxf(e.mind.error, 0.2), b); _line(e.mind.pos, e.mind.pos + Vector3.UP * 1.7, b); _line(eye, e.mind.pos + Vector3.UP * 1.0, Color(b, 0.25))

func _belief(w: AIMap, e: Enemy) -> void:
	for z in w.zone_pos.size():
		var p := e.mind.zone_p[z]; var q := w.zone_pos[z]
		for k in w.zone_links[z].size():
			if w.zone_links[z][k] > z: _line(q + Vector3.UP * 0.04, w.zone_pos[w.zone_links[z][k]] + Vector3.UP * 0.04, Color(0.6, 0.7, 0.8, 0.12))
		if p < 0.005: continue
		var c := Color(1.0, 0.85, 0.3, 0.85); var h := 0.15 + p * 3.0; var r := 0.2 + sqrt(p) * 0.9
		for i in 5: _ring(q + Vector3.UP * (0.05 + h * i / 4.0), r, c)
		for i in 4: _line(q + Vector3(cos(i * PI * 0.5) * r, 0.05, sin(i * PI * 0.5) * r), q + Vector3(cos(i * PI * 0.5) * r, 0.05 + h, sin(i * PI * 0.5) * r), c)

func _summary(d: AIDirector) -> void:
	var by := {}
	for e in d.enemies: by[e.state] = int(by.get(e.state, 0)) + 1
	var s := "opponents %d   evidence %d   pushing %d   flanking %d\nper tick: bodies %.0f us, minds %.0f us, worst %d us, late %d\n" % [d.alive_count(), d.evidence.size(), d.squad.pushers.size(), d.squad.flankers.size(), float(d.stats.move_us) / maxi(d.stats.ticks, 1), float(d.stats.think_us) / maxi(d.stats.ticks, 1), d.stats.worst_us, d.stats.late]
	for k: StringName in by: s += "%s %d   " % [tr(StringName("AI_STATE_" + String(k).to_upper())), by[k]]
	_text.text = s

func _line(a: Vector3, b: Vector3, c: Color) -> void:
	_any = true; _mesh.surface_set_color(c); _mesh.surface_add_vertex(a); _mesh.surface_set_color(c); _mesh.surface_add_vertex(b)
func _ring(p: Vector3, r: float, c: Color) -> void:
	for i in 20:
		var a := TAU * i / 20.0; var b := TAU * (i + 1) / 20.0; _line(p + Vector3(cos(a) * r, 0, sin(a) * r), p + Vector3(cos(b) * r, 0, sin(b) * r), c)
