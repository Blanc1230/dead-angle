class_name UiArt
extends RefCounted
## Pictures made by other areas, prepared for the size they are shown at. A missing picture is never an
## error: the caller gets null and draws its own fallback.
const WEAPONS := "res://assets/ui/weapons/%s.png"
static var _weapons := {}               ## "id/pixels" -> Texture2D

## Profile of a weapon, cut to its outline and reduced to `width` real pixels with a proper filter. The files
## have no mipmaps, so drawing them small directly would flicker.
static func weapon(id: StringName, width: int) -> Texture2D:
	var key := "%s/%d" % [id, width]
	if _weapons.has(key): return _weapons[key]
	var path := WEAPONS % id; var out: Texture2D = null
	if ResourceLoader.exists(path):
		var img := (load(path) as Texture2D).get_image()
		if img:
			if img.is_compressed(): img.decompress()
			var box := img.get_used_rect()
			if box.size.x > 8 and box.size.y > 8:
				img = img.get_region(box); img.convert(Image.FORMAT_RGBA8); img.resize(maxi(width, 8), maxi(roundi(float(width) * box.size.y / box.size.x), 4), Image.INTERPOLATE_LANCZOS); out = ImageTexture.create_from_image(img)
	_weapons[key] = out; return out

## The same for things that are shown inside a box instead of at a common scale: the utilities.
static var _shapes := {}                ## id -> width / height of the outline
static func fitted(id: StringName, box: Vector2, density: float) -> Texture2D:
	if not _shapes.has(id):
		var t := weapon(id, 200); _shapes[id] = t.get_size().aspect() if t else 0.0
	return weapon(id, roundi(minf(box.x, box.y * float(_shapes[id])) * density)) if _shapes[id] > 0.0 else null
