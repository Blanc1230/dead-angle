class_name UiMissionInfo
extends Control
## Sheet shown while the mission-information key is held. The game keeps running.
var _panel := ColorRect.new()
var _box := VBoxContainer.new()
var _facts: UiFacts
var _alpha := 0.0
var _clock := 0.0
var hud: UiHud
func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE; set_anchors_preset(Control.PRESET_FULL_RECT); _panel.mouse_filter = Control.MOUSE_FILTER_IGNORE; _box.mouse_filter = Control.MOUSE_FILTER_IGNORE
func _ready() -> void: add_child(_panel); _panel.add_child(_box)
func restyle() -> void: _alpha = 0.0; visible = false
func _process(delta: float) -> void:
	var want := Game.state == Game.State.PLAYING and Input.is_action_pressed(&"mission_info")
	if want and _alpha <= 0.0: _fill()
	_alpha = move_toward(_alpha, 1.0 if want else 0.0, delta / UiStyle.T_FAST) if not Settings.get_value(&"access/reduced_motion") else float(want); visible = _alpha > 0.0; modulate.a = _alpha
	if hud: hud.condition.covered = want; hud.objective.covered = want
	if not visible or not want: return
	_clock -= delta
	if _clock <= 0.0: _clock = 0.25; _facts.rows = _rows()
func _fill() -> void:
	for c in _box.get_children(): c.queue_free()
	var m: MapInfo = Game.maps[Game.config.map_id]; var margin := 96.0 if size.x >= 1760 else 56.0; var w := minf(size.x * 0.36, 620.0); _panel.color = Color(UiStyle.bg, 1.0 if UiStyle.contrast else 0.94)
	_box.position = Vector2(margin, size.y * 0.12); _box.size = Vector2(w - margin * 0.25, 0); _panel.size = Vector2(margin + w + 32, size.y); var o: Dictionary = Game.mission.call(&"objective_state")
	_text(&"MISSION_INFO", &"Caps"); _gap(16); _text(m.name_key, &"Title"); _gap(20); _text(StringName(tr(o.get("key", &""))), &"Sub"); _gap(24); _facts = UiFacts.new(); _facts.split = 0.42; _facts.rows = _rows(); _box.add_child(_facts)
func _rows() -> Array:
	var o: Dictionary = Game.mission.call(&"objective_state"); var c := Game.config; var out := [[tr(&"UI_MODE"), tr(StringName("MODE_" + String(c.mode).to_upper())) if not c.training else tr(&"MENU_TRAINING")], [tr(&"UI_DIFFICULTY"), tr(c.difficulty.name_key)], [tr(&"UI_ELAPSED"), UiText.clock(o.get("elapsed", 0.0))]]
	if int(o.get("total", 0)) > 0: out.append([tr(&"UI_PROGRESS"), "%d / %d" % [o.done, o.total]])
	if o.get("position") is Vector3 and Game.player:
		var p: Vector3 = o.position; var r: RoomVolume = Game.map.room_at(p + Vector3.UP); var d := "%d m" % roundi((Game.player as Node3D).global_position.distance_to(p)); out.append([tr(&"UI_LOCATION"), (tr(r.name_key) + "  " if r and r.name_key != &"" else "") + d])
	if Game.player:
		var here: RoomVolume = Game.map.room_at((Game.player as Node3D).global_position + Vector3.UP)
		if here and here.name_key != &"": out.append([tr(&"UI_YOU_ARE"), tr(here.name_key)])
	out.append([tr(&"UI_CONDITIONS"), tr((Game.maps[c.map_id] as MapInfo).conditions_key)]); return out
func _text(t: StringName, role: StringName) -> void: var l := Label.new(); l.text = t; l.theme_type_variation = role; l.uppercase = UiStyle.ROLES[role][8]; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; _box.add_child(l)
func _gap(h: float) -> void: var c := Control.new(); c.custom_minimum_size.y = h; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; _box.add_child(c)
