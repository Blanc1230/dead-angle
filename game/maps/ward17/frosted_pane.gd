extends BreakableGlass
## Privacy glass. People behind it are a blur, so it also hides them from the opponents' eyes until it breaks.
func _ready() -> void:
	super(); var veil := StaticBody3D.new(); veil.name = "Veil"; veil.collision_layer = Layers.SOFT; veil.collision_mask = 0; veil.set_meta(&"surface", &"glass")
	var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(size.x, size.y, 0.004); c.shape = b; veil.add_child(c); add_child(veil); broken.connect(veil.queue_free)
