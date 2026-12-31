class_name UiArm
extends UiItem
## Entry of the weapon list: name, class and the profile of the weapon. All profiles share one scale, so the
## list also tells how much of a doorway each of them takes.
const SCALE := 284.0                     ## logical pixels per metre
var weapon: WeaponData
var _picture: Texture2D
var _box := Vector2.ZERO

static func of(w: WeaponData, height: float) -> UiArm:
	var i := UiArm.new(); i.weapon = w; i.raw = w.display_name; i.look = Look.RADIO; i.row = height; return i

func _ready() -> void:
	accessibility_name = "%s, %s" % [weapon.display_name, tr(weapon.class_key)]; var k := minf(SCALE, SCALE * row / 92.0); var density := maxf(get_viewport().get_final_transform().get_scale().x, 0.5)
	_picture = UiArt.weapon(weapon.id, roundi(weapon.length_m * k * density))
	if _picture: _box = _picture.get_size() / density

func needed_width() -> float: return 26.0 + maxf(measure(&"Sub", raw), measure(&"Data", tr(weapon.class_key))) + 24.0 + _box.x

func _draw() -> void:
	var mid := roundf(size.y * 0.5); var s := 10.0; var r := Rect2(1, mid - s * 0.5, s, s); UiStyle.frame(self, r, (UiStyle.ink if selected else UiStyle.dim).lerp(UiStyle.focus, heat))
	if selected: draw_rect(r.grow(-2.0), UiStyle.good)
	var c := (UiStyle.ink if selected else UiStyle.dim).lerp(UiStyle.ink, heat); var two := size.y >= 62.0; var t := tr(weapon.class_key)
	put(&"Sub", raw, 26, mid - 3.0 if two else UiStyle.baseline(size.y, UiStyle.size_of(&"Sub")), c)
	if two: put(&"Data", t, 26, mid + 21.0, UiStyle.dim)
	elif _picture == null: put(&"Data", t, size.x - measure(&"Data", t), UiStyle.baseline(size.y, 15), UiStyle.dim)
	if _picture:                                       # the finish is dark, so the picture is lifted against the dark page
		var lit := maxf(heat, 0.72 if selected else 0.0); var g := lerpf(0.95, 1.75, lit); draw_texture_rect(_picture, Rect2(Vector2(size.x - _box.x, mid - _box.y * 0.5).round(), _box), false, Color(g, g, g * 0.985, lerpf(0.55, 1.0, lit)))
	draw_rect(Rect2(0, size.y - 1, size.x, UiStyle.hair), UiStyle.line)
	if heat > 0.0: draw_rect(Rect2(0, size.y - 2, size.x * heat, UiStyle.bold), UiStyle.focus)
