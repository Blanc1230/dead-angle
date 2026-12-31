class_name BreakableGlass
extends Node3D
## Pane in the local XY plane, origin in its centre. The first ordinary bullet cracks it, the second or a strong
## hit shatters it. The fracture is computed around the point of impact on a worker thread and drawn as one mesh.
signal cracked
signal broken
const SHADER := "res://shaders/glass_pane.gdshader"
const MAX_SHARDS := 96
const STRENGTH := 2.0                 ## ordinary bullets (34 damage) it withstands before falling
@export var size := Vector2(1.0, 2.0)
@export var thickness := 0.008
@export var wired := false            ## wire mesh holds the fragments: it cracks but never falls
@export var band := Vector2.ZERO      ## frosted safety stripe, height range above the lower edge
@export var dirt := 0.25
@export var pane_material: ShaderMaterial   ## optional, e.g. the rain window; must include glass_cracks
var moving := false                   ## part of a door leaf
var body: PhysicsBody3D
var stress := 0.0
var _mesh: MeshInstance3D
var _mat: ShaderMaterial
var _own_mat := false
var _hits: Array[Vector4] = []
var _state := 0                       ## 0 whole, 1 cracked, 2 breaking, 3 broken
var _task := -1
var _fracture: Dictionary = {}
var _shards: MeshInstance3D
var _shard_mat: ShaderMaterial
var _age := 0.0
var _life := 40.0
var _litter := PackedVector3Array()   ## where the shards came to lie
static var _fallen: Array[BreakableGlass] = []
static var _shared := {}

func _ready() -> void:
	body = AnimatableBody3D.new() if moving else StaticBody3D.new(); body.name = "Body"
	if moving: (body as AnimatableBody3D).sync_to_physics = false
	body.collision_layer = Layers.GLASS; body.collision_mask = 0; body.set_meta(&"surface", &"glass")
	var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(size.x, size.y, maxf(thickness, 0.006)); cs.shape = bs; body.add_child(cs); add_child(body)
	_mesh = MeshInstance3D.new(); _mesh.name = "Glass"; var bm := BoxMesh.new(); bm.size = Vector3(size.x, size.y, thickness); _mesh.mesh = bm; _mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_mesh)
	_mat = pane_material if pane_material else _material(); _mesh.material_override = _mat; set_process(false)

func _material() -> ShaderMaterial:
	var k := "%s|%s|%s|%.2f" % [size, wired, band, dirt]
	if not _shared.has(k):
		var m := ShaderMaterial.new(); m.shader = load(SHADER); m.set_shader_parameter(&"pane_size", size); m.set_shader_parameter(&"wire", 0.0127 if wired else 0.0); m.set_shader_parameter(&"band", band); m.set_shader_parameter(&"dirt", dirt)
		m.set_shader_parameter(&"grime", load("res://fx/tex/puff_noise.png")); m.set_shader_parameter(&"crack_map", load("res://fx/tex/crack.png")); _shared[k] = m
	return _shared[k]

## True for feet on shards that still lie there: a step on them sounds like glass and carries as far.
static func underfoot(feet: Vector3) -> bool:
	for p in _fallen:
		if p.global_position.distance_squared_to(feet) > 49.0: continue      # no shard flies that far
		for q in p._litter: if absf(q.y - feet.y) < 0.3 and Vector2(q.x - feet.x, q.z - feet.z).length_squared() < 0.07: return true
	return false

func is_broken() -> bool: return _state >= 2
func is_cracked() -> bool: return _state == 1

## One strike by a bullet or a blow. force 1 is an ordinary bullet; anything from 2 up breaks the pane at once.
## Without a force the weapon in the hands of `by` decides, and pellets of one shot add up.
func shatter(at: Vector3, direction: Vector3, by: Node = null, force := 0.0) -> void:
	if _state >= 2: return
	stress += force if force > 0.0 else _bullet_force(by)
	var p := to_local(at); var local := Vector2(clampf(p.x, -size.x * 0.5, size.x * 0.5), clampf(p.y, -size.y * 0.5, size.y * 0.5))
	if stress < STRENGTH or wired: _crack(local, at); return
	_break(local, at, direction, by)

func _bullet_force(by: Node) -> float:
	var rig: Object = by.get(&"weapons") if by else null; var data: WeaponData = rig.get(&"current") if rig else null
	if data == null: return 1.0
	return data.damage / 34.0 if data.pellets <= 1 else 0.55

func _crack(p: Vector2, at: Vector3) -> void:
	if not _own_mat: _own_mat = true; _mat = _mat.duplicate(); _mat.set_shader_parameter(&"crack_map", load("res://fx/tex/crack.png")); _mesh.material_override = _mat
	var reach := (0.10 if wired else clampf(minf(size.x, size.y) * 0.60, 0.12, 0.80)) * randf_range(0.8, 1.15)
	if _hits.size() < 6: _hits.append(Vector4(p.x, p.y, reach, randf() * TAU))
	else: _hits[randi() % 6] = Vector4(p.x, p.y, reach, randf() * TAU)
	var a := _hits.duplicate(); a.resize(6); _mat.set_shader_parameter(&"hits", a); _mat.set_shader_parameter(&"hit_count", _hits.size())
	AudioDirector.play(&"glass_crack", at); Events.noise.emit(at, 14.0, &"glass", null)
	if _state == 0: _state = 1; cracked.emit()
	if not wired and _task < 0 and _fracture.is_empty(): _start_fracture(p)

func _start_fracture(p: Vector2) -> void:
	var s := size; var th := thickness; var sd := randi(); _task = WorkerThreadPool.add_task(func() -> void: _fracture = Fracture.build(s, p, th, sd))

func _break(p: Vector2, at: Vector3, dir: Vector3, by: Node) -> void:
	_state = 2; body.collision_layer = 0
	if _task < 0 and _fracture.is_empty(): _start_fracture(p)
	set_meta(&"break", [p, dir]); set_process(true); _process(0.0)
	AudioDirector.play(&"glass_shatter", at); Events.glass_broken.emit(at, by); Events.noise.emit(at, 30.0, &"glass", by)
	Fx.glass_burst(Transform3D(global_basis.orthonormalized(), at), size, dir); broken.emit()

func _process(delta: float) -> void:
	if _state == 2:
		if _task >= 0:
			if not WorkerThreadPool.is_task_completed(_task): return
			WorkerThreadPool.wait_for_task_completion(_task); _task = -1
		_launch(); return
	_age += delta; _shard_mat.set_shader_parameter(&"age", _age)
	if _age > _life + 8.0 and not _litter.is_empty(): _litter.clear(); _fallen.erase(self)      # half of them are gone by now
	if _age > 4.0 and _age < _life - 1.0: set_process(false); get_tree().create_timer(_life - 4.5, false, true).timeout.connect(func() -> void: _age = _life - 0.5; set_process(true))
	elif _age > _life + 18.0: set_process(false)

func _launch() -> void:
	_state = 3; _mesh.visible = false
	for c in body.get_children(): (c as CollisionShape3D).set_deferred(&"disabled", true)
	var info: Array = get_meta(&"break"); var p: Vector2 = info[0]; var dir: Vector3 = info[1]; var out := (global_basis.inverse() * dir).normalized(); var centres: PackedVector3Array = _fracture.centres; var borders: PackedByteArray = _fracture.borders
	var up := (global_basis.inverse() * Vector3.UP).normalized(); var launch: Array[Vector4] = []; var land: Array[Vector4] = []; var space := get_world_3d().direct_space_state; var ray := PhysicsRayQueryParameters3D.new(); ray.collision_mask = Layers.WORLD | Layers.PROP
	_life = [12.0, 22.0, 34.0, 60.0][Settings.level(&"graphics/effects")]
	for i in MAX_SHARDS:
		if i >= centres.size(): launch.append(Vector4(0, 0, 0, -1)); land.append(Vector4.ZERO); continue
		var c := centres[i]; var r := Vector2(c.x, c.y) - p; var d := r.length(); var near := exp(-d * 3.2)
		var hold := borders[i] == 2 and randf() < 0.55 or borders[i] == 1 and randf() < 0.22 and d > 0.25
		var v := Vector3(out.x, out.y, 0) * near * 2.5 + Vector3(0, 0, signf(out.z) if absf(out.z) > 0.02 else 1.0) * (0.35 + 4.2 * near) * randf_range(0.6, 1.3)
		if randf() < 0.22: v.z *= -0.35
		v += Vector3(r.x, r.y, 0).normalized() * near * 1.6 + Vector3(randfn(0, 0.16), randfn(0, 0.16), randfn(0, 0.12))
		var from := global_transform * c; var fall := sqrt(2.0 * maxf(c.dot(up) + size.y * 0.5 + 0.6, 0.2) / 9.81); var flat := global_basis * (v - up * v.dot(up)) * fall
		ray.from = from; ray.to = from + flat; var wall := space.intersect_ray(ray)
		if not wall.is_empty(): v *= clampf(from.distance_to(wall.position) / maxf(flat.length(), 0.01) * 0.85, 0.05, 1.0); flat = global_basis * (v - up * v.dot(up)) * fall
		ray.from = from + flat; ray.to = ray.from + Vector3.DOWN * 9.0; var floor_hit := space.intersect_ray(ray); var ground := to_local(floor_hit.position).dot(up) if not floor_hit.is_empty() else c.dot(up) - 8.0
		launch.append(Vector4(v.x, v.y, v.z, -1.0 if hold else clampf(d * 0.045 + randf() * 0.02 + (0.10 * randf() if d > 0.5 else 0.0), 0.0, 0.5)))
		land.append(Vector4(ground, randf_range(-9.0, 9.0) * (0.4 + near), _life + randf() * 16.0, randf()))
		if not hold and not floor_hit.is_empty(): _litter.append(floor_hit.position)
	_fallen.append(self)
	_shard_mat = ShaderMaterial.new(); _shard_mat.shader = load("res://shaders/glass_shards.gdshader"); _shard_mat.set_shader_parameter(&"launch", launch); _shard_mat.set_shader_parameter(&"land", land); _shard_mat.set_shader_parameter(&"up", up); _shard_mat.set_shader_parameter(&"age", 0.0)
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _fracture.arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_shards = MeshInstance3D.new(); _shards.name = "Shards"; _shards.mesh = m; _shards.material_override = _shard_mat; _shards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _shards.custom_aabb = AABB(Vector3(-size.x * 0.5 - 2.5, -size.y * 0.5 - 6.0, -3.5), Vector3(size.x + 5.0, size.y + 7.0, 7.0)); _shards.visibility_range_end = 45.0; add_child(_shards); _fracture = {}
	get_tree().create_timer(0.42, false).timeout.connect(func() -> void: AudioDirector.play(&"glass_debris", global_position + Vector3.DOWN * size.y * 0.5))      # fragments reach the floor
	if moving: _shards.top_level = true; _shards.global_transform = global_transform      # the leaf may swing on, the shards may not

func _exit_tree() -> void:
	_fallen.erase(self)
	if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task); _task = -1
