extends SceneTree
func _initialize() -> void:
	var n: Node = (load("res://qa/bake_test/room.tscn") as PackedScene).instantiate(); root.add_child(n)
	for i in 30: await process_frame
	root.get_texture().get_image().save_png("res://../docs/qa/tmp/bake_test.png"); quit()
