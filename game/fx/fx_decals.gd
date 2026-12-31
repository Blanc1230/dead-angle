class_name FxDecals
extends Node3D
## Ring of reusable decals. Marks on moving things (doors, loose objects) follow them without being reparented,
## so freeing a map can never take a pooled decal with it.
const T := "res://fx/tex/"
const VARIANTS := {&"concrete": 3, &"plaster": 3, &"wood": 3, &"metal": 3, &"glass": 2, &"tile": 3, &"polymer": 2, &"fabric": 2, &"soil": 1, &"blood": 3, &"scorch": 1}
const MAX := 96
var _pool: Array[Decal] = []
var _on: Array[Node3D] = []            ## what each decal sticks to, null for the static world
var _local: Array[Transform3D] = []
var _next := 0
var _limit := 72
var _tex := {}
var _moving := 0
var live := 0

func _init() -> void:
	name = "Decals"; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for k: StringName in VARIANTS:
		var a := []
		for v: int in VARIANTS[k]: a.append([load("%s%s_%d_a.png" % [T, k, v]), load("%s%s_%d_n.png" % [T, k, v]), load("%s%s_%d_o.png" % [T, k, v])])
		_tex[k] = a
		for t: Array in a:      # hidden owners keep every texture in the decal atlas, so the first shot never rebuilds it
			var d := Decal.new(); d.texture_albedo = t[0]; d.texture_normal = t[1]; d.texture_orm = t[2]; d.visible = false; add_child(d)
	for i in MAX:
		var d := Decal.new(); d.visible = false; d.upper_fade = 0.02; d.lower_fade = 0.02; d.normal_fade = 0.35; d.distance_fade_enabled = true; d.distance_fade_begin = 13.0; d.distance_fade_length = 5.0; add_child(d); _pool.append(d); _on.append(null); _local.append(Transform3D.IDENTITY)

func set_limit(n: int) -> void:
	_limit = clampi(n, 8, MAX)
	for i in range(_limit, MAX): _release(i)
	_next = _next % _limit

func place(kind: StringName, at: Vector3, normal: Vector3, size: float, on: Node3D = null, roll := INF, tint := Color.WHITE, reach := 0.05) -> void:
	var i := _next; _next = (_next + 1) % _limit; var d := _pool[i]; _release(i)
	var t: Array = _tex[kind][randi() % (_tex[kind] as Array).size()]; d.texture_albedo = t[0]; d.texture_normal = t[1]; d.texture_orm = t[2]; d.modulate = tint
	var ref := Vector3.UP if absf(normal.y) < 0.9 else Vector3.BACK; var x := ref.cross(normal).normalized(); var up := normal.cross(x)     # texture top points up on walls
	var b := Basis(x, normal, -up); b = Basis(normal, roll if roll != INF else randf() * TAU) * b
	d.size = Vector3(size, reach, size); d.transform = Transform3D(b, at); d.distance_fade_begin = clampf(size * 110.0, 9.0, 22.0); d.visible = true; live += 1
	if on and _is_moving(on): _on[i] = on; _local[i] = on.global_transform.affine_inverse() * d.transform; _moving += 1

static func _is_moving(n: Node3D) -> bool: return n is AnimatableBody3D or n is RigidBody3D
func _release(i: int) -> void:
	if _pool[i].visible: _pool[i].visible = false; live -= 1
	if _on[i] != null: _moving -= 1
	_on[i] = null

func _process(_delta: float) -> void:
	if _moving == 0: return
	for i in _limit:
		var n: Variant = _on[i]
		if n == null: continue
		if not is_instance_valid(n) or not (n as Node3D).is_inside_tree() or not (n as Node3D).is_visible_in_tree(): _on[i] = null; _moving -= 1; _pool[i].visible = false; live -= 1; continue
		var w := (n as Node3D).get_global_transform_interpolated() * _local[i]
		if not w.is_equal_approx(_pool[i].transform): _pool[i].transform = w
func clear() -> void:
	for i in MAX: _release(i)
	_next = 0
