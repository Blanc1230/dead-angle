extends Node3D
## Parent of the light probe positions. The editor needs them for baking; the game only needs the baked data.
func _ready() -> void:
	if not Engine.is_editor_hint(): queue_free()
