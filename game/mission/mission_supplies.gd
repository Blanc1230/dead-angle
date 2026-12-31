class_name MissionSupplies
extends RefCounted
## Places ammunition, medical and utility pickups. How many depends on the difficulty.
const PICKUP_SCENE := "res://interact/pickup.tscn"
var _director: MissionDirector
var _rng: RandomNumberGenerator
var _root: Node3D
var _drop: Array[Node3D] = []
var _fallen := 0
var _every := 0.0                    ## opponents from one carried dressing to the next
var _next := INF

func _init(director: MissionDirector) -> void:
	_director = director; _rng = director.stream("supplies")
	_root = Node3D.new(); _root.name = "Supplies"; director.add_child(_root)

## A few finds along the way in clearance and recovery: generous for recruits, one or none in realism.
func scatter(avoid: Array[Marker3D] = []) -> void:
	var amount := roundi(lerpf(1.0, 5.0, _plenty()))
	var points := MissionPopulation.shuffled(_director.map.objective_points, _rng)
	for m: Marker3D in points:
		if amount <= 0: return
		if m in avoid or _director.population.reach_from(m.global_position).size() < 2: continue
		_place(["ammo", "medical", "ammo", "utility"][amount % 4], m.global_transform); amount -= 1

## Twice as many opponents are twice as many duels on the same hundred points of health. So in a crowded mission some of them carry a
## dressing that slips from the belt when they fall: healing comes where and when it was lost. The villa, whose `usual` crowd everything
## is balanced for, needs none.
func carried(people: int, usual: float) -> void:
	var count := roundi(maxf(people - usual, 0.0) * lerpf(0.30, 0.60, _plenty()))
	if count == 0: return
	_every = people / (count + 0.6); _next = _every; Events.enemy_died.connect(_on_fallen)

func _plenty() -> float: return clampf((_director.difficulty.ammo_factor - 0.75) / 0.75, 0.0, 1.0)

func _on_fallen(enemy: Node, _info: DamageInfo) -> void:
	_fallen += 1
	if _fallen < _next or not is_instance_valid(enemy): return
	_next += _every; var at := (enemy as Node3D).global_position; var space := (enemy as Node3D).get_world_3d().direct_space_state; var turn := _rng.randf() * TAU
	for k in 8:                                                  # beside him, on the floor, not in a wall or under a table top
		var p := _director.population.on_mesh(at + Vector3(cos(turn + k * PI * 0.25), 0, sin(turn + k * PI * 0.25)) * 0.55); var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.6, p + Vector3.DOWN * 0.4, Layers.WORLD))
		if ground.is_empty() or absf(p.y - at.y) > 0.4 or Vector2(p.x - at.x, p.z - at.z).length() < 0.35 or not space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.9, p + Vector3.UP * 0.5, Layers.SOLID)).is_empty(): continue
		var d := _place("medical", Transform3D(Basis(Vector3.UP, turn), at + Vector3.UP * 0.95)); var fall := d.create_tween()
		fall.tween_property(d, ^"global_position", ground.position, 0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_callback(func() -> void: AudioDirector.play(&"gear_far", d.global_position, -4.0)); return

## A resupply between waves: at a reachable point that costs a short walk, shown by the objective marker.
func deliver(wave: int) -> void:
	for d in _drop:
		if is_instance_valid(d): d.queue_free()
	_drop.clear()
	var from := _director.player.global_position; var best: Marker3D = null; var score := INF
	for m in _director.map.objective_points:
		var w := _director.population.walk(from, m.global_position)
		if w == INF or _director.population.reach_from(m.global_position).size() < 2: continue
		var s := absf(w - 9.0) + _rng.randf() * 3.0
		if s < score: score = s; best = m
	if best == null: push_error("No supply point can be reached"); return
	var kinds: Array[String] = ["ammo", "medical"]
	if wave % 2 == 0: kinds.append("medical")          # the longer the evening, the more wounds one dressing leaves open
	elif wave > 1: kinds.append("utility")
	for i in kinds.size():
		_drop.append(_place(kinds[i], best.global_transform.translated_local(Vector3((i - (kinds.size() - 1) * 0.5) * 0.42, 0, 0))))

func position() -> Variant:
	for d in _drop:
		if is_instance_valid(d) and not d.is_queued_for_deletion(): return d.global_position
	return null

func _place(kind: String, where: Transform3D) -> Node3D:
	var p: Node3D = (load(PICKUP_SCENE) as PackedScene).instantiate(); p.set(&"kind", kind)
	_root.add_child(p); p.global_transform = where; p.add_to_group(&"pickup")
	return p
