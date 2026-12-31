class_name MapRoot
extends Node3D
## Root of every playable map. The assembler fills these arrays; gameplay reads only this API.
const LightLeft := preload("res://maps/light_left.gd")
@export var map_id: StringName
@export var environment: Environment
@export var player_starts: Array[Marker3D] = []
@export var enemy_spawns: Array[EnemySpawn] = []
@export var wave_spawns: Array[EnemySpawn] = []
@export var objective_points: Array[Marker3D] = []
@export var extraction_points: Array[Marker3D] = []
@export var cover_points: Array[Marker3D] = []        ## -Z faces the threat side
@export var camera_marks: Array[Marker3D] = []        ## named viewpoints for previews and QA
@export var rooms: Array[RoomVolume] = []
@export var doors: Array[Node3D] = []
@export var nav_region: NavigationRegion3D
func _ready() -> void:
	if Engine.is_editor_hint(): return
	if environment: Settings.register_environment(environment)
	# One size of tile for all lamps. With the engine's four sizes the big tiles run out in a house full of lamps, the
	# lamps take them from each other every frame and up to 600 shadow draws are repeated for a picture that stands still.
	for i in 4: get_viewport().set("positional_shadow_atlas_quad_%d" % i, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_16)
	# a room that keeps much of its light without its lamps is no hiding place; one that really gets dark stays as dark as it was made
	var left: Dictionary = LightLeft.SHARE.get(map_id, {})
	for r in rooms: if left.has(r.room_id): r.dark_light = maxf(r.dark_light, r.base_light * left[r.room_id])
	_soften(); Settings.changed.connect(_soften)
	_frame_probes(); Events.light_switched.connect(_retake)
	if has_node(^"Lightmap"): get_tree().node_added.connect(_take_probe_light)
func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_take_probe_light): get_tree().node_added.disconnect(_take_probe_light)
## A lamp draws its shadow in steps of one shadow pixel, which look like saw teeth on door frames and on folds of cloth. So the edge is
## smoothed over several of them, over more where they are finer, and finer ones take more steps away from the surface itself.
const EDGE := [[3.0, 1.0], [3.0, 1.0], [4.0, 2.0], [4.0, 2.0]]      ## blur and normal bias, for each level of the option Shadows
func _soften(key: StringName = &"graphics/shadows", _v: Variant = null) -> void:
	if key != &"graphics/shadows": return
	var e: Array = EDGE[Settings.level(key)]
	for l: Light3D in find_children("*", "Light3D", true, false): if l.shadow_enabled and not l is DirectionalLight3D and l.light_bake_mode != Light3D.BAKE_STATIC: l.shadow_blur = e[0]; l.shadow_normal_bias = e[1]
const STILL := 1 << 2                                               ## render layer of the building as it was built
const STOREY := 1 << 3                                              ## render layer of the lamps in the lowest storey, the storeys above follow
## A reflection probe takes one picture of its room and keeps it. Whoever moves would stay in the window panes and polished floors for
## ever, so it sees only the building, no people, weapons or loose things. It also takes the picture without shadows: a lamp in the cellar
## would light the hall through the floor. So it sees only the lamps of its own storeys.
func _frame_probes() -> void:
	var floors: Array[float] = []
	for r in rooms: var y := r.position.y - r.size.y * 0.5; if not floors.any(func(f: float) -> bool: return absf(f - y) < 1.5): floors.append(y)
	floors.sort()
	for v: VisualInstance3D in find_children("*", "VisualInstance3D", true, false):
		if v is Light3D and not v is DirectionalLight3D: v.layers |= STOREY << maxi(floors.bsearch(v.global_position.y) - 1, 0)
		elif not v.get_parent() is RigidBody3D: v.layers |= STILL
	for p: ReflectionProbe in find_children("*", "ReflectionProbe", true, false):
		var low := p.global_position.y - p.size.y * 0.5; p.cull_mask = STILL
		for i in floors.size(): if floors[i] < low + p.size.y - 1.0 and (i == floors.size() - 1 or floors[i + 1] > low + 1.0): p.cull_mask |= STOREY << i
## Lamps that went on or off belong into the picture. Any change of a probe asks for a new one; the second waits for tubes that stutter.
func _retake(room: StringName, _on: bool, _by: Node) -> void:
	var p := get_node_or_null("Probes/Probe_%s" % room) as ReflectionProbe
	for wait: float in [0.0, 1.4]:
		if wait > 0.0: await get_tree().create_timer(wait).timeout
		if is_instance_valid(p): p.max_distance = p.max_distance
## Whatever joins a finished map moves: people, weapons, casings. The engine lights such meshes from the baked light
## probes only when they are marked dynamic; with the default they stay black between the live lamps.
func _take_probe_light(n: Node) -> void:
	if n is GeometryInstance3D and (n as GeometryInstance3D).gi_mode == GeometryInstance3D.GI_MODE_STATIC: (n as GeometryInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
func room_at(p: Vector3) -> RoomVolume:
	var best: RoomVolume = null
	for r in rooms:
		if r.contains(p) and (best == null or r.volume() < best.volume()): best = r
	return best
## 0 (black) .. 1 (fully lit). Used by AI so darkness really hides the player.
func light_level(p: Vector3) -> float:
	var r := room_at(p)
	return r.visibility() if r else 0.35
func camera_mark(mark: String) -> Marker3D:
	for m in camera_marks:
		if String(m.name) == mark: return m
	return null
