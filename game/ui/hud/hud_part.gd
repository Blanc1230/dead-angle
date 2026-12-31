extends Control
## Piece of the HUD: fades in when something changed, stays or leaves depending on the configuration.
var hud: UiHud
var hold := INF                      ## seconds the piece stays after a change; INF keeps it
var _age := 0.0
var _alpha := 0.0
var allowed := true
var covered := false                 ## the mission sheet lies over this piece

func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE; modulate.a = 0.0

## Something the player should notice: show the piece again.
func wake() -> void: _age = 0.0; queue_redraw()

func fade(delta: float) -> void:
	_age += delta; var to := 1.0 if allowed and not covered and (_age < hold or urgent()) else 0.0
	_alpha = move_toward(_alpha, to, delta / (0.12 if to > _alpha or covered else 0.45)); modulate.a = _alpha; visible = _alpha > 0.0

func urgent() -> bool: return false

## Darkens the picture behind a piece. Over a dark room it cannot be seen, over a white wall it keeps the text legible.
func backing(r: Rect2, strength := 0.62) -> void:
	if UiStyle.contrast: draw_rect(r, Color(0, 0, 0, 0.82)); return
	draw_texture_rect(_feather(), r.grow_individual(56, 34, 56, 34), false, Color(0, 0, 0, strength))

static var _soft: Texture2D
static func _feather() -> Texture2D:
	if _soft: return _soft
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64: for x in 64: img.set_pixel(x, y, Color(1, 1, 1, smoothstep(0.0, 0.34, 0.5 - absf(x / 63.0 - 0.5)) * smoothstep(0.0, 0.42, 0.5 - absf(y / 63.0 - 0.5))))
	_soft = ImageTexture.create_from_image(img); return _soft

## Text over a picture: a tight dark edge keeps it legible without a glow.
func put(role: StringName, text: String, at: Vector2, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var f := UiStyle.font_of(role); var s := UiStyle.size_of(role); var t := UiStyle.upper(role, text); at = at.round()
	draw_string_outline(f, at, t, align, width, s, 4, Color(0, 0, 0, 0.62 * color.a)); draw_string(f, at, t, align, width, s, color)

func bar(r: Rect2, color: Color) -> void:
	draw_rect(r.grow(1.0), Color(0, 0, 0, 0.5 * color.a)); draw_rect(r, color)
