extends "res://maps/ward17/ward_curtain.gd"
## Heavy lined drape of the villa: linen in a few deep folds that lets no light through.
func _ready() -> void:
	super(); var t := "res://assets/textures/surf/linen_"
	for k: Array in [[&"pleats", roundf(size.x * 4.3)], [&"depth", 1.25], [&"crease", 0.8], [&"tile", 0.27], [&"fabric_c", load(t + "c.webp")], [&"fabric_n", load(t + "n.webp")]]: _mat.set_shader_parameter(k[0], k[1])
