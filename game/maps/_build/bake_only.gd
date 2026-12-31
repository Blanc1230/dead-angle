extends MeshInstance3D
## Geometry that exists only while light is baked in the editor.
func _init() -> void:
	if not Engine.is_editor_hint(): visible = false
func _ready() -> void:
	if not Engine.is_editor_hint(): queue_free()
