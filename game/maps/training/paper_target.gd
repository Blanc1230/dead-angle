extends StaticBody3D
## A sheet of paper on a stand. Every round leaves a hole that stays, scores by its distance from the middle and
## appears on the screen of the lane. Fires `scored` for whoever leads the lesson; group "paper_targets".
signal scored(points: int, total: int, hits: int)
const KEEP := 48                       ## holes drawn; older ones make room
const HOLE := 0.0042
@export var size := Vector2(0.46, 0.74)
@export var kind := 0                  ## 0 figure, 1 rings, 2 civilian: hits count against the shooter
@export var screen: MeshInstance3D
@export var digits: Label3D
var hits := 0
var total := 0
var holes := PackedVector4Array()      ## x, y in metres from the middle of the sheet, z points, w 1 = used
var _paint: ShaderMaterial
var _paper: ShaderMaterial
func _ready() -> void:
	add_to_group(&"paper_targets"); holes.resize(KEEP); var sheet := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = size; sheet.mesh = q; sheet.rotation.y = PI; sheet.position.z = -0.0036; sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paper = ShaderMaterial.new(); _paper.shader = load("res://maps/shaders/arch_paper_holes.gdshader"); _paper.set_shader_parameter(&"size", size); sheet.material_override = _paper; sheet.visibility_range_end = 30.0; add_child(sheet)
	if screen: _paint = ShaderMaterial.new(); _paint.shader = load("res://maps/shaders/arch_spotter.gdshader"); _paint.set_shader_parameter(&"size", size); _paint.set_shader_parameter(&"kind", kind); screen.material_override = _paint
	_show()
## Middle of the scoring area, where a careful shot goes.
func centre() -> Vector2: return Vector2(0, 0.0 if kind == 1 else -0.03)
func points_at(p: Vector2) -> int:
	var d := p.distance_to(centre())
	if kind == 1: return clampi(10 - int(d / 0.0225), 0, 10)
	if Vector2(p.x, p.y - 0.265).length() < 0.062: return 10           # the head
	var inside := absf(p.x) < 0.165 and p.y < 0.17
	return clampi(10 - int(d / 0.034), 5, 10) if inside else 0
func take_damage(info: DamageInfo) -> void:
	var l := to_local(info.position); var p := Vector2(-l.x, l.y); var points := points_at(p) * (-1 if kind == 2 else 1)
	holes[hits % KEEP] = Vector4(p.x, p.y, points, 1.0); hits += 1; total += points; _show(); scored.emit(points, total, hits)
func clear() -> void: hits = 0; total = 0; holes.fill(Vector4.ZERO); _show()
func _show() -> void:
	for m in [_paper, _paint]: if m: m.set_shader_parameter(&"holes", holes); m.set_shader_parameter(&"newest", (hits - 1) % KEEP if hits else -1)
	if digits: digits.text = "%d / %d" % [hits, total]
