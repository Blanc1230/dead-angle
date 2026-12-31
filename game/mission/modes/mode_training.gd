class_name ModeTraining
extends MissionMode
## A guided round through the training hall: one short exercise at a time, checked by what the player really does,
## each of them skippable, and a timed run through a small house at the end that gives a result.
## The map marks the places with Marker3D "Lesson_<n>_<name>" and "Target_<n>_<name>_<k>" (docs/maps/training_plan.md).
## Without them the same exercises work anywhere, with targets at the opponent spawns.
const MOVE_GOAL := 6.0
const RUN_GOAL := 0.8               ## seconds
const DUCK_GOAL := 1.4              ## metres on foot while crouched
const NEAR := 1.8
const HOUSE_TARGETS := 8
const HOUSE_ROOMS := ["hall_", "south_", "corridor"]
const REMIND := 22.0                ## seconds without success before the way to skip is mentioned again
const SKIP_KEYS := [KEY_ENTER, KEY_BACKSPACE, KEY_N, KEY_K]
const SET_DOWN := 1.6               ## seconds between the last target and the result
## id (text key TRAIN_<id>), actions named in the text, marker that shows the place, only with that marker
const STEPS: Array[Dictionary] = [
	{id = &"MOVE", keys = [&"move_forward", &"move_left", &"move_back", &"move_right"], at = "Lesson_1_move"}, {id = &"SPRINT", keys = [&"sprint"]}, {id = &"CROUCH", keys = [&"crouch"], at = "Lesson_2_lean"},
	{id = &"LEAN", keys = [&"lean_left", &"lean_right"], at = "Lesson_2_lean"}, {id = &"DOOR", keys = [&"interact"], at = "Lesson_3_door"}, {id = &"PEEK", keys = [&"interact"], at = "Lesson_3_peek"},
	{id = &"AIM", keys = [&"aim"], at = "Lesson_4_lane"}, {id = &"FIRE", keys = [&"fire"], at = "Lesson_4_lane"}, {id = &"RELOAD", keys = [&"reload"], at = "Lesson_5_reload"}, {id = &"SWAP", keys = [&"weapon_primary", &"weapon_secondary"], at = "Lesson_5_reload"},
	{id = &"FIREMODE", keys = [&"fire_mode"], at = "Lesson_5_firemode"}, {id = &"LIGHT", keys = [&"flashlight"], at = "Lesson_6_dark"}, {id = &"DARK", keys = [], at = "Lesson_6_dark_inside", only = true},
	{id = &"UTILITY", keys = [&"utility"], at = "Lesson_7_throw"}, {id = &"PLAN", keys = [], at = "Lesson_8_plan", only = true}, {id = &"READY", keys = [], at = "Lesson_8_house", only = true}, {id = &"HOUSE", keys = []},
]
var steps: Array[Dictionary] = []   ## those of STEPS that this map and this equipment allow
var step := 0
var done := 0                       ## exercises completed, not skipped
var skipped := 0
var downed := 0
var targets: Array[TrainingTarget] = []
var house: Array[TrainingTarget] = []
var house_time := 0.0
var _inside := false                ## the clock of the house runs
var _marks := {}                    ## name -> Marker3D
var _amount := 0.0                  ## progress inside one exercise
var _hit := false                   ## what an event has already proved
var _last := Vector3.ZERO
var _pause := 0.0
var _time := 0.0
var _weapon: WeaponData
var _mode := 0
var _uses := 0
var _skip_held := true
var _end := -1.0
var _down := {}                     ## house targets that fell during the run; one that was still lying from before does not count
var _before := {}                   ## shots and hits when the house run began

func prepare() -> void:
	var holder := director.map.get_node_or_null(^"Markers")
	if holder:
		for m in holder.get_children():
			if m is Marker3D and (String(m.name).begins_with("Lesson_") or String(m.name).begins_with("Target_")): _marks[String(m.name)] = m
	var root := Node3D.new(); root.name = "Targets"; add_child(root); _place_house(root)
	for n: String in _marks:
		if n.begins_with("Target_"): var t := _target(root, _marks[n].global_position, (_marks[n] as Node3D).global_rotation.y); t.name = n
	if targets.is_empty(): for t in house: targets.append(t)       # a hall without lanes: the same steel serves both
	var modes: int = (Game.weapons[director.config.primary] as WeaponData).modes.size()
	for s in STEPS:
		if s.get("only", false) and not _marks.has(s.at): continue
		if s.id == &"FIREMODE" and modes < 2: continue
		if s.id == &"DARK" and not _marks.has("Target_6_dark_1"): continue
		steps.append(s)
	Events.player_damaged.connect(func(_i: DamageInfo, _h: float) -> void: director.player.health = director.player.max_health)      # nothing can be failed here
	Events.door_changed.connect(func(_d: Node, _o: bool, by: Node) -> void: _prove(&"DOOR", by == director.player))
	Events.utility_changed.connect(func(_id: StringName, n: int) -> void: _prove(&"UTILITY", n < _uses); _uses = n)
	Events.flash_detonated.connect(_on_flash)
	Settings.changed.connect(func(key: StringName, _v: Variant) -> void: if key == &"bindings" or key == &"game/language": director.refresh_objective())

func _target(root: Node3D, at: Vector3, yaw: float) -> TrainingTarget:
	var t := TrainingTarget.new(); t.position = at; t.rotation.y = yaw; root.add_child(t); t.downed.connect(_on_downed); targets.append(t); return t

## A new choice of posts each time, spread over the rooms, never in a chair and never in sight of the start.
func _place_house(root: Node3D) -> void:
	var in_house := func(s: EnemySpawn) -> bool: return HOUSE_ROOMS.any(func(p: String) -> bool: return String(s.room_id).begins_with(p))
	var posts: Array = director.map.enemy_spawns.filter(in_house); var per_room := {}; var from := director.start.global_position
	if posts.size() < HOUSE_TARGETS: posts = director.map.enemy_spawns.duplicate()
	for pass_limit: int in [1, 2, 9]:
		for s: EnemySpawn in MissionPopulation.shuffled(posts, director.stream("house%d" % pass_limit)):
			if house.size() >= HOUSE_TARGETS or s.posture in [&"sit", &"lean"] or per_room.get(s.room_id, 0) >= pass_limit or s.global_position.distance_to(from) < 4.0: continue
			if house.any(func(o: TrainingTarget) -> bool: return o.position.distance_to(s.global_position) < 2.0): continue
			var t := _target(root, s.global_position, _open_side(s.global_position + Vector3.UP * 1.2)); targets.erase(t); house.append(t); per_room[s.room_id] = per_room.get(s.room_id, 0) + 1

## Yaw that turns the plate (-Z) towards the longest free line of sight.
func _open_side(from: Vector3) -> float:
	var space := director.map.get_world_3d().direct_space_state; var best := 0.0; var longest := 0.0
	for i in 16:
		var a := TAU * i / 16.0; var d := Vector3(-sin(a), 0, -cos(a)); var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + d * 20.0, Layers.SIGHT))
		var l: float = from.distance_to(hit.position) if hit else 20.0
		if l > longest: longest = l; best = a
	return best

func begin() -> void:
	if not _marks.is_empty(): for t in house: t.fall()             # the house is set up when the pupil stands at its door
	_enter_step(); director.get_tree().create_timer(1.5).timeout.connect(remind)

func house_targets() -> int: return house.size()
func current() -> StringName: return steps[step].id if step < steps.size() else &"DONE"

# ---------------------------------------------------------------- exercises
func _enter_step() -> void:
	var p := director.player; var rig := p.weapons; _amount = 0.0; _hit = false; _time = 0.0; _last = p.global_position; _weapon = rig.current; _mode = rig.fire_mode(); _uses = rig.utility_count
	match current():
		&"UTILITY":
			if rig.utility_count == 0: rig.add_utility(1)
			if rig.utility_id == &"dressing": p.health = minf(p.health, p.max_health * 0.55)      # there must be something to dress
		&"READY": _raise_house()
		&"HOUSE": _raise_house()
	director.refresh_objective()

func _raise_house() -> void: for t in house: t.stays_down = true; t.stand_up()

func _prove(id: StringName, ok := true) -> void: if ok and current() == id: _hit = true

## True when the exercise is done. Events have set _hit, everything else is read from the player.
func _check(id: StringName, delta: float) -> bool:
	var p := director.player; var rig := p.weapons; var moved := Vector2(p.global_position.x - _last.x, p.global_position.z - _last.z).length(); _last = p.global_position
	match id:
		&"MOVE": _amount += moved; return _near(2.2) if _place() else _amount > MOVE_GOAL
		&"SPRINT": _amount += delta if p.is_sprinting() else 0.0; return _amount > RUN_GOAL
		&"CROUCH": _amount += moved if p.stance == &"crouch" else 0.0; return _amount > DUCK_GOAL
		&"LEAN": _amount += delta if absf(p.lean) > 0.6 else 0.0; return _amount > 0.5
		&"PEEK":
			var ajar := director.map.doors.any(func(d: Door) -> bool: return d.passage_centre().distance_to(p.global_position) < 3.2 and d.openness > 0.03 and d.openness < 0.55 and not d.is_moving())
			_amount = _amount + delta if ajar else 0.0; return _amount > 0.4
		&"AIM": _amount = _amount + delta if rig.is_aiming() else 0.0; return _amount > 0.5
		&"RELOAD": return rig.is_reloading()
		&"SWAP": return rig.current != _weapon
		&"FIREMODE":
			if rig.current != _weapon: _weapon = rig.current; _mode = rig.fire_mode()       # drawing another weapon is not a change of mode
			return rig.fire_mode() != _mode
		&"LIGHT": return p.is_light_on()
		&"PLAN": return _near(2.6)
		&"READY": return _near(1.5)
	return _hit

func tick(delta: float) -> void:
	if _end >= 0.0:
		_end -= delta
		if _end < 0.0: director.end(&"complete")
		return
	if step >= steps.size(): return
	if _pause > 0.0:
		_pause -= delta
		if _pause <= 0.0: _advance()
		return
	_time += delta
	if _time > REMIND: _time = 0.0; remind()
	var id := current(); var skip_now := _skip_pressed()
	if id == &"HOUSE": _run_house(delta, skip_now)
	elif _check(id, delta): done += 1; _pause = 0.9; AudioDirector.play_ui(&"ui_confirm", -6.0)
	elif skip_now: skip()

func _advance() -> void: step += 1; _enter_step()

## The clock starts with the first step inside, or at once in a hall without a house.
func _run_house(delta: float, skip_now: bool) -> void:
	if not _inside:
		var r := director.map.room_at(director.player.global_position + Vector3.UP)
		_inside = not _marks.has("Lesson_8_house") or (r != null and HOUSE_ROOMS.any(func(p: String) -> bool: return String(r.room_id).begins_with(p)))
		if _inside: _before = {shots = director.stats.shots, hits = director.stats.hits, noise = director.stats.noise}
	else: house_time += delta
	if skip_now: skip(); return
	if _down.size() == house.size(): done += 1; step += 1; _end = SET_DOWN; director.refresh_objective()

func _on_downed(target: TrainingTarget, zone: StringName) -> void:
	downed += 1; director.stats.kills = downed; _prove(&"FIRE"); _prove(&"DARK", String(target.name).begins_with("Target_6")); _prove(&"HEAD", zone == &"head")
	if current() == &"HOUSE" and target in house: _down[target] = true; director.refresh_objective()

## A device that lands in the room behind the opening takes the target there with it.
func _on_flash(at: Vector3, radius: float, _by: Node) -> void:
	for t in targets:
		if t.alive and t.global_position.distance_to(at) < radius * 0.6: t.fall(6.0)

# ---------------------------------------------------------------- skipping
static func _skip_key() -> Key:
	for k: Key in SKIP_KEYS:
		if not Settings.bindings.values().any(func(b: Array) -> bool: return OS.get_keycode_string(k) in b): return k
	return KEY_ENTER
static func skip_label() -> String: return OS.get_keycode_string(_skip_key())
func _skip_pressed() -> bool:
	var held := Input.is_physical_key_pressed(_skip_key()); var fresh := held and not _skip_held; _skip_held = held; return fresh
func skip() -> void:
	skipped += 1
	if current() == &"HOUSE": step += 1; director.end(&"aborted")      # without the run there is nothing to judge
	else: _advance()
func remind() -> void:
	if step < steps.size() and _end < 0.0: Events.subtitle.emit(StringName(tr(&"TRAIN_SKIP").format({key = skip_label()})), 4.0)

# ---------------------------------------------------------------- what the interface shows
func _place() -> Marker3D: return _marks.get(steps[step].get("at", "")) if step < steps.size() else null
func _near(radius: float) -> bool: var m := _place(); return m != null and m.global_position.distance_to(director.player.global_position) < radius
func progress() -> Vector2i: return Vector2i(done, steps.size())
func planned_enemies() -> int: return house.size()
## Texts name the keys the player has really bound, so they are formatted here and not looked up again.
func objective() -> Dictionary:
	if step >= steps.size(): return {key = &"OBJ_TRAINING_FREE", done = downed, total = 0, position = null}
	var labels := PackedStringArray(); var m := _place(); var at: Variant = m.global_position if m else null
	for a: StringName in steps[step].keys: labels.append(Settings.binding_label(a))
	var text := StringName(tr(StringName("TRAIN_" + String(current()))).replace("{keys}", " / ".join(labels)))
	if current() == &"HOUSE": return {key = text, done = _down.size(), total = house.size(), position = null}
	return {key = text, done = step, total = steps.size(), position = at}
func details() -> Dictionary: return {step = step, exercise = current(), downed = downed, completed = done, skipped = skipped, house_time = house_time}
## The result judges the run through the house: its time, its shots.
func adjust(r: Dictionary) -> void:
	r.time = house_time; r.enemies_total = house.size(); r.kills = _down.size()
	r.shots -= _before.get("shots", r.shots); r.hits -= _before.get("hits", r.hits); r.headshots = mini(r.headshots, r.hits); r.noise -= _before.get("noise", r.noise)
