extends StaticBody3D
## Etched film on a partition: opaque to eyes, nothing to a body or a bullet. It goes when its pane goes.
func _ready() -> void:
	var p := get_parent()
	if p.has_signal(&"broken"): p.connect(&"broken", func() -> void: collision_layer = 0)
func shatter(_at: Vector3, _dir: Vector3, _by: Node = null, _force := 0.0) -> void: pass
