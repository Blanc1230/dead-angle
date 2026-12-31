class_name UiStyle
extends RefCounted
## Palette, type scale and Theme of the whole interface. One family carries everything: IBM Plex Sans for
## Latin, IBM Plex Sans TC for Chinese, IBM Plex Mono for data. Sizes are logical pixels at 1080 lines.
const FONTS := "res://assets/fonts/"
const LATIN := "IBMPlexSans-VF.ttf"          ## variable, so every Latin weight is exact
const CJK := {200: "IBMPlexSansTC-ExtraLight.ttf", 300: "IBMPlexSansTC-Light.ttf", 400: "IBMPlexSansTC-Regular.ttf", 500: "IBMPlexSansTC-Medium.ttf"}
const MONO := {300: "IBMPlexMono-Light.ttf", 400: "IBMPlexMono-Regular.ttf"}
## Ascent and descent of every line box in units of the size. The files differ, the layout must not.
const ASCENT := 1.16
const DESCENT := 0.288
const TRIM_TOP := 0.91                       ## the same for large type, whose box ends near the capitals
const TRIM_BOTTOM := 0.148
const UNIT := 8
const GUTTER := 24
const T_FAST := 0.12
const T_PAGE := 0.18
## role -> [face, weight, size en, size zh, tracking en, tracking zh, colour, trimmed line box, upper case]
const ROLES := {
	&"Display": ["title", 230, 122, 112, 0.055, 0.10, "ink", true, true],
	&"Title": ["sans", 260, 56, 54, 0.045, 0.06, "ink", true, true],
	&"Heading": ["sans", 280, 34, 32, 0.01, 0.03, "ink", true, false],
	&"Sub": ["sans", 380, 22, 22, 0.0, 0.02, "ink", false, false],
	&"Body": ["sans", 390, 18, 18, 0.0, 0.0, "ink", false, false],
	&"Quiet": ["sans", 390, 17, 17, 0.0, 0.0, "dim", false, false],
	&"Caps": ["sans", 500, 14, 15, 0.11, 0.10, "dim", false, true],
	&"Data": ["mono", 400, 15, 16, 0.03, 0.03, "dim", false, false],
	&"DataInk": ["mono", 400, 15, 16, 0.03, 0.03, "ink", false, false],
	&"Figure": ["mono", 250, 40, 40, 0.0, 0.0, "ink", true, false],
	&"Menu": ["sans", 300, 34, 34, 0.05, 0.10, "ink", true, true],
	&"Item": ["sans", 400, 18, 18, 0.0, 0.03, "ink", false, false],
	&"Action": ["sans", 500, 17, 18, 0.10, 0.12, "ink", false, true],
}
static var bg := Color("0B0C0B")
static var panel := Color("141614")
static var ink := Color("E8E3D8")
static var dim := Color("8C8D86")
static var faint := Color("60615B")          ## large inactive titles, disabled rows
static var line := Color("E8E3D8", 0.17)
static var line_strong := Color("E8E3D8", 0.42)
static var focus := Color("C98A2B")
static var danger := Color("8E2F26")
static var danger_ink := Color("C75A4C")     ## the same red, light enough for thin marks over a picture
static var good := Color("5D6B4E")           ## reached or chosen: a full bar, a new best, the mark of the chosen entry
static var zh := false
static var contrast := false
static var hair := 1.0                       ## hairline: a whole number of physical pixels
static var bold := 2.0
static var heavy := 3.0
static var thin := 1.0                       ## finest mark: one logical pixel, but in a small window never less than a physical one, or it falls between two rows
static var k := 1.0                          ## display size factor for short or tall logical heights
static var _fonts := {}

static func refresh(logical: Vector2, density := 1.0) -> Theme:
	hair = maxf(roundf(density), 1.0) / density; bold = maxf(roundf(2.0 * density), 1.0) / density; heavy = maxf(roundf(3.0 * density), 1.0) / density; thin = maxf(1.0, 1.0 / density)
	zh = TranslationServer.get_locale().begins_with("zh")
	contrast = Settings.get_value(&"access/high_contrast")
	k = clampf(minf(logical.y / 1080.0, logical.x / 1720.0), 0.66, 1.12)
	bg = Color.BLACK if contrast else Color("0B0C0B"); panel = Color("101110") if contrast else Color("141614")
	ink = Color.WHITE if contrast else Color("E8E3D8"); dim = Color("CFCDC4") if contrast else Color("8C8D86")
	faint = Color("9B9B93") if contrast else Color("60615B")
	line = Color(ink, 0.45 if contrast else 0.17); line_strong = Color(ink, 0.8 if contrast else 0.42)
	# checked by simulation (source/ui/check_vision.py): focus and warning stay at least 60 delta E apart, both 40 from the text
	match str(Settings.get_value(&"access/colorblind")):
		"deutan": focus = Color("6FA8DC"); danger = Color("9A5B0E"); danger_ink = Color("F2A130"); good = Color("8C8D86")
		"protan": focus = Color("6FA8DC"); danger = Color("9A6A0E"); danger_ink = Color("F2B530"); good = Color("8C8D86")
		"tritan": focus = Color("4FB3A5"); danger = Color("8C1D34"); danger_ink = Color("E0425A"); good = Color("8C8D86")
		_: focus = Color("C98A2B"); danger = Color("8E2F26"); danger_ink = Color("C75A4C"); good = Color("5D6B4E")
	if contrast: focus = focus.lightened(0.25); danger_ink = danger_ink.lightened(0.2); good = good.lightened(0.25)
	return _theme()

static func size_of(role: StringName) -> int:
	var r: Array = ROLES[role]; var s := float(r[3] if zh else r[2])
	return roundi(s * k) if r[7] and s > 36 else roundi(s * lerpf(1.0, k, 0.5)) if r[7] else roundi(s)

static func font_of(role: StringName) -> Font:
	var r: Array = ROLES[role]; var s := size_of(role)
	return face(r[0], r[1], s, roundi(s * float(r[5] if zh else r[4])), r[7])

static func color_of(role: StringName) -> Color: return ink if ROLES[role][6] == "ink" else dim
static func upper(role: StringName, s: String) -> String: return s.to_upper() if ROLES[role][8] else s

## Font of one weight and size. All files get the same line box, so a language never moves the layout.
static func face(kind: String, weight: int, size: int, tracking := 0, trimmed := false) -> Font:
	var key := "%s/%d/%d/%d/%s/%s" % [kind, weight, size, tracking, trimmed, zh]
	if _fonts.has(key): return _fonts[key]
	var ts := TextServerManager.get_primary_interface(); var v := FontVariation.new(); v.spacing_glyph = tracking
	if kind == "mono":
		v.base_font = _file(_near(MONO, weight)); v.fallbacks = [_file(_near(CJK, weight))]
		v.opentype_features = {ts.name_to_tag("calt"): 0, ts.name_to_tag("liga"): 0}
	elif zh and kind == "sans": v.base_font = _file(_near(CJK, weight))          # contains matching Latin letters; a fallback would raise every line
	else: v.base_font = _file(LATIN); v.variation_opentype = {ts.name_to_tag("wght"): weight}; v.fallbacks = [_file(_near(CJK, weight))]
	v.spacing_top = roundi(((TRIM_TOP if trimmed else ASCENT) - v.base_font.get_ascent(1000) / 1000.0) * size)
	v.spacing_bottom = roundi(((TRIM_BOTTOM if trimmed else DESCENT) - v.base_font.get_descent(1000) / 1000.0) * size)
	_fonts[key] = v; return v

static func _file(name: String) -> Font: return load(FONTS + name)
static func _near(files: Dictionary, weight: int) -> String:
	var best: int = files.keys()[0]
	for w: int in files: if absi(w - weight) < absi(best - weight): best = w
	return files[best]

## Empty space left of the first character. Large type is moved by it so that stems stand on the margin.
static func bearing(role: StringName, text: String) -> float:
	return bearing_of(font_of(role), size_of(role), upper(role, text)) if text != "" else 0.0

static func bearing_of(f: Font, s: int, text: String) -> float:
	var ts := TextServerManager.get_primary_interface(); var rid := f.get_rids()[0]; var glyph := ts.font_get_glyph_index(rid, s, text.unicode_at(0), 0)
	return maxf(ts.font_get_glyph_offset(rid, Vector2i(s, 0), glyph).x - 2.0, 0.0) if glyph != 0 else 0.0     # the glyph image has a border

static func frame(on: CanvasItem, r: Rect2, c: Color) -> void:
	var h := hair / clampf(on.get_global_transform().get_scale().x, 0.25, 1.0)          # stays whole in the reduced display of the settings
	on.draw_rect(Rect2(r.position, Vector2(r.size.x, h)), c); on.draw_rect(Rect2(r.position.x, r.end.y - h, r.size.x, h), c)
	on.draw_rect(Rect2(r.position.x, r.position.y + h, h, r.size.y - h * 2.0), c); on.draw_rect(Rect2(r.end.x - h, r.position.y + h, h, r.size.y - h * 2.0), c)

## Baseline that centres capitals and Chinese characters optically in a line of the given height.
static func baseline(height: float, size: int) -> float: return roundf(height * 0.5 + size * 0.365)

static func _theme() -> Theme:
	var t := Theme.new(); t.default_font = font_of(&"Body"); t.default_font_size = size_of(&"Body")
	t.set_color("font_color", "Label", ink); t.set_constant("line_spacing", "Label", 4 if zh else 2)
	for role: StringName in ROLES:
		t.set_type_variation(role, "Label"); t.set_font("font", role, font_of(role)); t.set_font_size("font_size", role, size_of(role)); t.set_color("font_color", role, color_of(role))
		t.set_constant("line_spacing", role, 0 if ROLES[role][7] else (5 if zh else 3))
	for sb: String in ["VScrollBar", "HScrollBar"]:
		for n: String in ["scroll", "scroll_focus"]: t.set_stylebox(n, sb, flat(line, 1))
		t.set_stylebox("grabber", sb, flat(dim, 1)); t.set_stylebox("grabber_highlight", sb, flat(ink, 1)); t.set_stylebox("grabber_pressed", sb, flat(ink, 1))
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new()); t.set_stylebox("focus", "ScrollContainer", StyleBoxEmpty.new())
	return t

static func flat(c: Color, pad := 0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new(); b.bg_color = c; b.anti_aliasing = false; b.set_content_margin_all(pad); return b

static func key_label(action: StringName) -> String: return Settings.binding_label(action)
