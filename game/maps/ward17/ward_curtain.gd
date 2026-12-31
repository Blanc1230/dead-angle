extends Curtain
## The cloth moves in its vertex shader, which would make every lamp in reach redraw its shadow map each frame.
## A plain sheet that follows the drawn width casts the shadow instead.
var _sheet: MeshInstance3D
func _ready() -> void:
	super(); var cloth := get_node(^"Cloth") as MeshInstance3D; cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; cloth.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC        # otherwise the light probes ignore it and it stays black
	_sheet = MeshInstance3D.new(); _sheet.name = "Shade"; _sheet.mesh = BoxMesh.new(); (_sheet.mesh as BoxMesh).size = Vector3(1, 1, 0.012); _sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; add_child(_sheet); _match()
func _fit() -> void: super(); if _sheet: _match()
func _match() -> void: _sheet.position = _shape_node.position; _sheet.scale = Vector3(_shape.size.x, _shape.size.y, 1.0)
