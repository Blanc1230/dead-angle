class_name UiEquipment
extends Control
## What the player carries into the mission: both weapons in profile at one scale, and the utility in a box.
const SCALE := 236.0                     ## logical pixels per metre
const GAP := 28.0
const DEVICE := Vector2(92, 54)
var _cells: Array = []                   ## [caps, name, WeaponData or utility id, then the picture, size of the picture]
func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE; custom_minimum_size.y = 148
static func of(primary: WeaponData, secondary: WeaponData, utility: StringName, count: int) -> UiEquipment:
	var e := UiEquipment.new(); e._cells = [[&"UI_PRIMARY", primary.display_name, primary], [&"UI_SECONDARY", secondary.display_name, secondary], [&"UI_UTILITY", "%s × %d" % [TranslationServer.translate(StringName("UTIL_" + String(utility).to_upper())), count], utility]]; return e
func _ready() -> void:
	var k := maxf(get_viewport().get_final_transform().get_scale().x, 0.5)
	for c: Array in _cells:
		var w: WeaponData = c[2] if c[2] is WeaponData else null; var t := UiArt.weapon(w.id, roundi(w.length_m * SCALE * k)) if w else UiArt.fitted(c[2], DEVICE, k); c.append(t); c.append(t.get_size() / k if t else Vector2.ZERO)
func _natural(i: int) -> float: return maxf(UiControl.measure(&"DataInk", _cells[i][1]), maxf(UiControl.measure(&"Caps", tr(_cells[i][0])), (_cells[i][4] as Vector2).x * _shrink()))
## Large text leaves less room for the pictures; they get smaller together and keep their proportion.
func _shrink() -> float: return clampf(size.x / 700.0, 0.6, 1.0)
func needed_width() -> float: return _natural(0) + _natural(1) + _natural(2) + GAP * 2.0

func _draw() -> void:
	draw_rect(Rect2(0, 0, size.x, UiStyle.hair), UiStyle.line); var spare := maxf(size.x - needed_width(), 0.0) * 0.5; var x := 0.0
	for i in _cells.size():
		var c: Array = _cells[i]; var label := tr(c[0])
		draw_string(UiStyle.font_of(&"Caps"), Vector2(x, 24), UiStyle.upper(&"Caps", label), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.size_of(&"Caps"), UiStyle.dim)
		draw_string(UiStyle.font_of(&"DataInk"), Vector2(x, 48), c[1], HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.size_of(&"DataInk"), UiStyle.ink)
		if c[3]: var box: Vector2 = c[4] * _shrink(); draw_texture_rect(c[3], Rect2(Vector2(x, 62.0 + (78.0 - box.y) * 0.5).round(), box), false, Color(1.5, 1.5, 1.48) if c[2] is WeaponData else Color.WHITE)
		x = roundf(x + _natural(i) + GAP + spare)
	draw_rect(Rect2(0, size.y - 1, size.x, UiStyle.hair), UiStyle.line)
