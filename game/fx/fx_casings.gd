class_name FxCasings
extends Node3D
## Ejected cases: a light integrator with one ray per step instead of rigid bodies. They bounce, ring and rest.
const MAX := 48
## radius, length, rim radius, material tint, sound prefix (completed by the floor material)
const KINDS := {
	&"pistol": [0.0049, 0.019, 0.0049, Color(0.78, 0.60, 0.33), "casing_brass_"],
	&"rifle": [0.0048, 0.045, 0.0048, Color(0.76, 0.58, 0.32), "casing_brass_"],
	&"shell": [0.0102, 0.062, 0.0110, Color(0.25, 0.30, 0.21), "casing_hull_"],
}
const DT := 1.0 / 60.0
class Casing:
	var node: MeshInstance3D; var kind: StringName; var vel := Vector3.ZERO; var spin := Vector3.ZERO; var at := Vector3.ZERO; var prev := Vector3.ZERO; var rot := Quaternion.IDENTITY; var prev_rot := Quaternion.IDENTITY; var bounces := 0; var age := 0.0; var flying := false; var radius := 0.005; var on: Node3D
var _all: Array[Casing] = []
var _mesh := {}
var _next := 0
var _limit := 40
var _flying := 0
var _clock := 0.0
var _ray := PhysicsRayQueryParameters3D.new()

func _init() -> void:
	name = "Casings"; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; _ray.collision_mask = Layers.SOLID
	for k: StringName in KINDS: _mesh[k] = _build(KINDS[k], k == &"shell", k == &"rifle")
	for i in MAX:
		var c := Casing.new(); c.node = MeshInstance3D.new(); c.node.visible = false; c.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; c.node.visibility_range_end = 14.0; c.node.mesh = _mesh[&"rifle"]; add_child(c.node); _all.append(c)

## Case along +Y with its middle at the origin: rim, extraction groove, body, shoulder and an open dark mouth.
static func _build(k: Array, shell: bool, necked: bool) -> ArrayMesh:
	var r: float = k[0]; var l: float = k[1]; var h := l * 0.5; var brass := StandardMaterial3D.new(); brass.albedo_color = Color(0.78, 0.60, 0.33); brass.metallic = 1.0; brass.roughness = 0.27; var inside := StandardMaterial3D.new(); inside.albedo_color = Color(0.05, 0.04, 0.03); inside.roughness = 0.9
	var mk := MeshKit.new(); mk.xf = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO); var at := Transform3D.IDENTITY
	if shell:
		var hull := StandardMaterial3D.new(); hull.albedo_color = k[3]; hull.roughness = 0.42
		mk.use(brass).lathe(at, PackedVector2Array([Vector2(0, -h), Vector2(0.003, -h), Vector2(0.0034, -h + 0.0004), Vector2(k[2], -h), Vector2(k[2], -h + 0.0016), Vector2(r + 0.0002, -h + 0.0018), Vector2(r + 0.0002, -h + 0.016), Vector2(r, -h + 0.0162)]), 16)
		mk.use(hull).lathe(at, PackedVector2Array([Vector2(r, -h + 0.016), Vector2(r, h - 0.006), Vector2(r * 0.93, h), Vector2(r * 0.84, h)]), 16); mk.use(inside).lathe(at, PackedVector2Array([Vector2(r * 0.84, h), Vector2(r * 0.8, h - 0.012), Vector2(0, h - 0.014)]), 16)
	else:
		var p := PackedVector2Array([Vector2(0, -h), Vector2(0.0022, -h), Vector2(0.0024, -h + 0.0003), Vector2(k[2] - 0.0003, -h), Vector2(k[2], -h + 0.0004), Vector2(k[2], -h + 0.0012), Vector2(r * 0.84, -h + 0.0016), Vector2(r * 0.84, -h + 0.0026), Vector2(r, -h + 0.0034)])
		if necked: p.append_array([Vector2(r * 0.94, h - 0.0105), Vector2(r * 0.66, h - 0.0062), Vector2(r * 0.65, h)])
		else: p.append(Vector2(r * 0.97, h))
		var m := p[-1].x; mk.use(brass).lathe(at, p, 14); mk.use(brass).lathe(at, PackedVector2Array([Vector2(m, h), Vector2(m - 0.0005, h)]), 14); mk.use(inside).lathe(at, PackedVector2Array([Vector2(m - 0.0005, h), Vector2(m - 0.0006, h - 0.004), Vector2(0, h - 0.006)]), 14)
	return mk.build()

static func kind_of(k: StringName) -> StringName:
	var s := String(k).to_lower()
	if KINDS.has(k): return k
	if "shell" in s or "12" in s or "shot" in s: return &"shell"
	if "9" in s or "pistol" in s or "smg" in s or "kitec" in s: return &"pistol"
	return &"rifle"

func set_limit(n: int) -> void:
	_limit = clampi(n, 4, MAX); _next = _next % _limit
	for i in range(_limit, MAX): _hide(_all[i])
func _hide(c: Casing) -> void:
	if c.flying: _flying -= 1
	c.flying = false; c.node.visible = false; c.on = null

func eject(xf: Transform3D, velocity: Vector3, kind: StringName) -> void:
	var c := _all[_next]; _next = (_next + 1) % _limit; _hide(c); c.kind = kind_of(kind); c.node.mesh = _mesh[c.kind]; c.radius = KINDS[c.kind][0]
	c.at = xf.origin; c.prev = c.at; c.rot = (xf.basis.orthonormalized() * Basis(Vector3.RIGHT, -PI * 0.5)).get_rotation_quaternion(); c.prev_rot = c.rot; c.vel = velocity * randf_range(0.88, 1.12) + Vector3(randfn(0, 0.12), randfn(0, 0.14), randfn(0, 0.12))
	c.spin = Vector3(randfn(0, 14), randfn(0, 9), randfn(0, 14)) + xf.basis.y * 12.0; c.bounces = 0; c.age = 0.0; c.flying = true; _flying += 1; c.node.transform = Transform3D(Basis(c.rot), c.at); c.node.visible = true

func _physics_process(delta: float) -> void:
	if _flying == 0: return
	_clock += delta
	if _clock < DT * 0.99: return
	_clock = fmod(_clock, DT); var space := get_world_3d().direct_space_state
	for c in _all:
		if c.flying: _step(c, space)

func _process(_d: float) -> void:
	if _flying == 0: return
	var f := clampf((_clock + get_physics_process_delta_time() * Engine.get_physics_interpolation_fraction()) / DT, 0.0, 1.0)
	for c in _all:
		if c.flying: c.node.transform = Transform3D(Basis(c.prev_rot.slerp(c.rot, f)), c.prev.lerp(c.at, f))

func _step(c: Casing, space: PhysicsDirectSpaceState3D) -> void:
	c.prev = c.at; c.prev_rot = c.rot; c.age += DT; c.vel.y -= 9.81 * DT; c.vel *= 1.0 - 0.25 * DT
	var w := c.spin.length(); if w > 0.01: c.rot = (Quaternion(c.spin / w, w * DT) * c.rot).normalized()
	var to := c.at + c.vel * DT; _ray.from = c.at; _ray.to = to + c.vel.normalized() * c.radius; var hit := space.intersect_ray(_ray)
	if hit.is_empty():
		c.at = to
		if c.age > 6.0: _hide(c)
		return
	var n: Vector3 = hit.normal; var into := c.vel.dot(n); c.at = hit.position + n * c.radius; c.bounces += 1
	if into >= 0.0: return
	var surf := Surface.of(hit.collider); var soft := surf in [&"carpet", &"fabric", &"soil", &"flesh"]; var e := 0.12 if soft else (0.28 if surf in [&"wood", &"vinyl", &"plaster", &"wet"] else 0.42)
	var along := c.vel - n * into; c.vel = along * (0.35 if soft else 0.72) - n * into * e * randf_range(0.7, 1.2) + Vector3(randfn(0, 0.10), 0, randfn(0, 0.10)) * minf(-into, 1.0)
	c.spin = c.spin * 0.55 + n.cross(along) / c.radius * 0.10 + Vector3(randfn(0, 3), randfn(0, 3), randfn(0, 3)) * minf(-into, 1.0)
	if c.bounces <= 3 and -into > (0.35 if not soft else 1.2):
		var floor_kind := "soft" if soft or c.kind == &"shell" and surf in [&"wood", &"vinyl"] else ("wood" if surf in [&"wood", &"vinyl", &"plastic"] and c.kind != &"shell" else ("metal" if surf == &"metal" and c.kind != &"shell" else "hard")); AudioDirector.play(StringName(KINDS[c.kind][4] + floor_kind), c.at, linear_to_db(clampf(-into / 2.6, 0.08, 1.0)), 0.10)
	if n.y > 0.7 and (-into < 0.42 or c.bounces > 7):       # lies down on its side, any heading
		c.flying = false; _flying -= 1; var axis := (Basis(c.rot) * Vector3.UP).slide(n); axis = axis.normalized() if axis.length() > 0.05 else n.cross(Vector3(randf() - 0.5, 0, randf() - 0.5)).normalized()
		c.at = hit.position + n * (c.radius if c.kind != &"shell" else 0.0104); c.node.transform = Transform3D(Basis(axis.cross(n), axis, n) * Basis(Vector3.UP, randf() * TAU), c.at)
func flying() -> int: return _flying
func clear() -> void:
	for c in _all: _hide(c)
	_flying = 0; _next = 0
