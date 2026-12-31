class_name Surface
## Physical surface vocabulary shared by footsteps, impacts, decals and occlusion.
const TYPES: Array[StringName] = [&"concrete", &"plaster", &"wood", &"glass", &"metal", &"tile", &"vinyl", &"carpet", &"fabric", &"plastic", &"stone", &"soil", &"wet", &"flesh", &"paper"]
## Colliders carry their surface as metadata "surface" (StringName), set by the map assembler.
static func of(collider: Object) -> StringName:
	if collider == null: return &"concrete"
	if collider.has_meta(&"surface"): return collider.get_meta(&"surface")
	var p: Node = (collider as Node).get_parent() if collider is Node else null
	if p and p.has_meta(&"surface"): return p.get_meta(&"surface")
	return &"concrete"
