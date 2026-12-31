extends Node
## Packs source/player/flashlight_cookie.png into the texture resource used by the torch.
func run() -> void:
	var im := Image.load_from_file(ProjectSettings.globalize_path("res://").path_join("../source/player/flashlight_cookie.png")); im.convert(Image.FORMAT_RGB8); im.generate_mipmaps()
	print("SAVE ", error_string(ResourceSaver.save(ImageTexture.create_from_image(im), "res://player/flashlight_cookie.res", ResourceSaver.FLAG_COMPRESS)))
