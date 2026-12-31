extends Node
## Draws everything a mission can show once while the loading screen hides it, so that no first shot, wound or broken
## pane has to wait for the graphics driver. On the first start after an installation the driver compiles every
## material, which takes minutes; later it finds the results in its cache and this costs a fraction of a second.
## The interface stays alive meanwhile: only as much is drawn per frame as the frame can bear.
## Order: materials() with the building before it enters the tree, then reveal() and extras() in the finished world.
## Extras come last on purpose: inside baked light, with reflection probes and the final environment, the engine uses
## other variants of every shader. What was shown before that would be compiled a second time in the middle of play.
const AIR: Array[StringName] = [&"ssao_enabled", &"ssil_enabled", &"glow_enabled", &"volumetric_fog_enabled", &"fog_enabled", &"ssr_enabled"]
const LAYER := 1 << 19               ## render layer of whatever is being shown; nothing else uses it
const SLOW_MS := 90.0                ## a frame longer than this halves the next portion
const QUICK_MS := 24.0
const FIRST_AFTER := 2.5             ## seconds after which it is clearly not a routine start
const ACT := 6.0                     ## what one step of extras() counts on the progress bar, in materials
## What the other parts count, as shares of materials(): the second variants, the building as it enters, the people, all seen once, the rest
const SECOND := 0.4
const WORLD := 0.1
const CROWD := 0.35
const REVEAL := 0.1
const CALM := 0.15
const CALM_LIMIT := 40.0             ## seconds
const RATE := 14.0                   ## shader variants a Mac compiles per second, roughly; only for the progress bar
const Recovery := preload("res://mission/recovery_item.gd")
var report: Callable                 ## (fraction, text)
var alive: Callable                  ## () -> bool, false as soon as the player has left the loading screen
var visible_run := true              ## false without a window: nothing to compile
static var blind := false            ## a test ran behind another window, nothing was drawn
static var slow: Array[String] = []  ## what took longer than 100 ms the last time, for tests
static var phases := {}              ## [seconds, shader variants asked for] of every part the last time, for tests
static var frames: Array[String] = []  ## every long or expensive frame, for tests
static var late := 0                 ## shader variants that a drawn frame asked for and so had to wait for, for tests; should be 0
static var first_start := false      ## the driver had to compile since the program was started
var _phase := ""
var _more := false                   ## extras() will follow
var _occluding := false              ## occlusion culling waits for the worker threads in every frame, and the loading screen would wait with it while they compile
static var _hold := {}               ## one user of every shader that was ever shown, see _keep
var _cold := false                   ## the driver is compiling: everything is compiled before it is shown
static var _extras_done := false
static var _air_known := false
static var _settled := 0             ## shader variants asked for when the worker threads were last seen idle
var _light: LightmapGI               ## the baked light of the building, borrowed until it is in the tree itself
var _lamp := RID()                   ## the instance of whichever baked light is in the tree
var _camera: Camera3D
var _stage: Node3D
var _began := 0
var _done := 0.0                     ## of _total
var _total := 1.0
var _kinds := 60.0                   ## distinct materials of the building, the measure of all progress

func _ready() -> void:
	_began = Time.get_ticks_msec(); slow.clear(); frames.clear(); late = 0; phases.clear(); _variants(); _camera = Camera3D.new(); _camera.cull_mask = LAYER; _camera.fov = 100.0; _camera.near = 0.05; _camera.far = 8000.0
	_occluding = ProjectSettings.get_setting("rendering/occlusion_culling/use_occlusion_culling", false); get_viewport().use_occlusion_culling = false
	add_child(_camera); _stage = Node3D.new(); add_child(_stage); _aim(Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 0)))
## Occlusion culling back on, and its first frame, which is a long one, still behind the cover.
func _occlude() -> bool: get_viewport().use_occlusion_culling = _occluding; return await _frame()
func _exit_tree() -> void: get_viewport().use_occlusion_culling = _occluding; _sleep(false)
func _aim(at: Transform3D) -> void: _camera.global_transform = at; _camera.make_current(); _stage.global_transform = at.translated_local(Vector3(0, 0, -2.6))

# ---------------------------------------------------------------- the screen meanwhile
## Hides the 3D picture below the interface (layer 10). With `words` it also says what is going on.
func cover(words: bool) -> void:
	var layer := CanvasLayer.new(); layer.layer = 5; add_child(layer); var bg := ColorRect.new(); bg.color = UiStyle.bg; bg.set_anchors_preset(Control.PRESET_FULL_RECT); layer.add_child(bg)
	if not words: return
	var c := Control.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); layer.add_child(c); c.draw.connect(_draw_words.bind(c)); get_tree().process_frame.connect(c.queue_redraw)

static var _asked := 0
static func _count() -> int: return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)) + int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH))
func _variants() -> int: var n := _count(); var new := n - _asked; _asked = n; return new
func _elapsed() -> float: return (Time.get_ticks_msec() - _began) / 1000.0
func _draw_words(c: Control) -> void:
	if _elapsed() < 1.0: return
	var x := minf(c.size.x * 0.05, 96.0); var w := minf(c.size.x * 0.32, 560.0); var y := c.size.y - 96.0
	c.draw_string(UiStyle.font_of(&"Sub"), Vector2(x, y - 28.0), _text(), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.size_of(&"Sub"), UiStyle.ink)
	if _elapsed() > FIRST_AFTER:
		c.draw_string(UiStyle.font_of(&"Quiet"), Vector2(x, y + 36.0), tr(&"LOAD_FIRST_NOTE"), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.size_of(&"Quiet"), UiStyle.dim)
	c.draw_rect(Rect2(x, y, w, 1.0), UiStyle.line_strong); c.draw_rect(Rect2(x, y - 1.0, w * _done / _total, 3.0), UiStyle.ink)
func _text() -> String:
	return tr(&"LOAD_WARM") if _elapsed() < FIRST_AFTER else tr(&"LOAD_FIRST_MISSION" if _more else &"LOAD_FIRST_COUNT").format({n = int(_done), m = int(_total)})

## One drawn frame. False when the player has left.
func _frame() -> bool:
	if report.is_valid(): report.call(_done / _total, StringName(_text()))
	var drawn := Engine.get_frames_drawn(); var waited := Time.get_ticks_msec(); var u := Time.get_ticks_usec(); var known := _count()
	while Engine.get_frames_drawn() == drawn:          # nothing is drawn while another window covers this one: go on when the player is back
		await get_tree().process_frame
		if alive.is_valid() and not alive.call(): return false
		if QA.is_active() and Engine.get_frames_drawn() == drawn and (blind or Time.get_ticks_msec() - waited > 3000): blind = true; break      # a test must not wait for a window that stays covered
	var ms := (Time.get_ticks_usec() - u) / 1000.0; var fresh := _count() - known
	if ms > 250.0 or fresh > 30: frames.append("%.2f s %s: %.0f ms, %d variants" % [_elapsed(), _phase, ms, fresh])
	return not alive.is_valid() or bool(alive.call())

# ---------------------------------------------------------------- the building
static func _geometry(n: Node) -> Array:
	var out := n.find_children("*", "GeometryInstance3D", true, false)
	if n is GeometryInstance3D: out.append(n)
	return out

## The fewest things that together use every combination of material, vertex format and lightmap: [{g, surface}].
## surface is -1 for whatever is not a mesh.
static func _distinct(scene: Node, known := {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for g: GeometryInstance3D in _geometry(scene):
		var m := g as MeshInstance3D
		if m == null: out.append({g = g, surface = -1}); continue
		if m.mesh == null: continue
		for s in m.mesh.get_surface_count():
			var mat := m.get_active_material(s); var form := (m.mesh as ArrayMesh).surface_get_format(s) if m.mesh is ArrayMesh else m.mesh.get_class().hash()
			var k := hash([mat.get_rid() if mat else RID(), form, m.gi_mode == GeometryInstance3D.GI_MODE_STATIC, m.skin != null, m.material_overlay])
			if not known.has(k): known[k] = true; out.append({g = g, surface = s})
	return out

## Compiles the materials of a building that is not in the tree yet, a few at a time. All at once they would stop the
## picture for half a minute on a first start. Skin lets light through: with the first such material the engine wants every
## material of the tree in a second variant (366 at once, 41 s). So a mission shows one before the building; the menu needs none.
func materials(building: Node, with_extras: bool) -> bool:
	_more = with_extras; var list: Array = _distinct(building).filter(func(d: Dictionary) -> bool: return d.surface >= 0); _kinds = maxf(list.size(), 1.0)
	_total = _kinds * (1.0 + REVEAL + (SECOND + WORLD + CROWD + CALM if with_extras else 0.0)) + (_acts([]).size() * ACT if with_extras and not _extras_done else 0.0)
	_borrow_light(building); await _borrow_air(building as MapRoot, with_extras); _phase = "second"
	if not await _compiled() or with_extras and not await _show_skin(): return false
	_phase = "materials"; var t := _elapsed(); var ok := await _portions(list, func(part: Array) -> Array: return part.map(func(d: Dictionary) -> Node3D: return _put(_copy(d.g, d.surface))), 1.0)
	phases.materials = [snappedf(_elapsed() - t, 0.01), _variants()]; return ok

## The engine notices skin when it draws with such a material in the tree. The camera must not see it: whatever is seen in that
## very frame would wait for all the others.
func _show_skin() -> bool:
	var skin := MeshInstance3D.new(); skin.mesh = BoxMesh.new(); var m := StandardMaterial3D.new(); m.subsurf_scatter_enabled = true; m.subsurf_scatter_strength = 0.1; skin.material_override = m; _put(skin)
	var on: bool = await _compiled() and await _frame() and await _compiled(_kinds * SECOND); skin.queue_free(); return on

## The building has just entered the tree. What its doors, panes and lamps made for themselves is compiled before any lamp or
## reflection probe draws it.
func entered() -> bool: _phase = "world"; return await _compiled(_kinds * WORLD)

## Puts the stage into the light of the building, at its first start.
func _borrow_light(building: Node) -> void:
	var m := building as MapRoot; var found := building.find_children("*", "LightmapGI", true, false)
	if m == null or m.player_starts.is_empty() or found.is_empty() or (found[0] as LightmapGI).light_data == null: return
	_light = LightmapGI.new(); _light.light_data = (found[0] as LightmapGI).light_data; add_child(_light); _lamp = _light.get_instance(); _light.global_transform = _place_in(building, found[0])
	_aim(Transform3D(Basis.IDENTITY, _place_in(building, m.player_starts[0]).origin + Vector3.UP * 1.5))
## Reflections and ambient occlusion have shaders of their own. The menu does without reflections.
func _borrow_air(m: MapRoot, reflections: bool) -> void:
	if m == null or m.environment == null: return
	var e := m.environment.duplicate() as Environment; _camera.environment = e
	if reflections: Settings.register_environment(e)
	else: e.ssr_enabled = false
	if _air_known: return
	_air_known = true; _phase = "air"; var wanted := AIR.filter(func(k: StringName) -> bool: return e.get(k))      # each effect has shaders of its own: one per frame
	for k: StringName in wanted: e.set(k, false)
	await _frame()
	for k: StringName in wanted: e.set(k, true); await _frame()
static func _place_in(root: Node, n: Node3D) -> Transform3D:
	var at := n.transform; var up := n.get_parent()
	while up is Node3D and up != root: at = (up as Node3D).transform * at; up = up.get_parent()
	return at

## Everything that is in the tree now, seen once in its final place with its lightmap.
func reveal(world: Node3D, at: Transform3D) -> bool:
	if _light: _light.free(); _light = null
	_camera.environment = null; var lamps := world.find_children("*", "LightmapGI", true, false); _lamp = (lamps[0] as LightmapGI).get_instance() if not lamps.is_empty() else RID()
	_phase = "reveal"; phases.world = [0.0, _variants()]; _aim(at); var t := _elapsed(); var list := _distinct(world)
	if not await _compiled(_kinds * CROWD if _more else 0.0): return false
	var ok := await _portions(list, _in_place, _kinds * REVEAL / maxf(list.size(), 1.0))
	phases.reveal = [snappedf(_elapsed() - t, 0.01), _variants()]; return ok if _more else ok and await _occlude()

func _in_place(part: Array) -> Array:
	var out := []
	for d: Dictionary in part: if not out.has(d.g): out.append(d.g)
	return out
static func _plain() -> StandardMaterial3D:
	if not _hold.has(&"plain"): _hold[&"plain"] = StandardMaterial3D.new()
	return _hold[&"plain"]

## `make` turns a part of the list into nodes to show. Nodes on the stage are removed afterwards.
func _portions(list: Array, make: Callable, weight: float) -> bool:
	var portion := 2; var i := 0
	while i < list.size():
		var part := list.slice(i, i + portion); i += part.size(); var t := Time.get_ticks_usec(); var nodes: Array = make.call(part)
		for n: Node in nodes: _keep_all(n)
		var lit := _lend_light(nodes)
		if (_cold or i == part.size()) and not await _compiled(): _return_light(lit); _clear(nodes); return false
		t = Time.get_ticks_usec(); var on := await _expose(nodes); _return_light(lit); _clear(nodes); var ms := (Time.get_ticks_usec() - t) / 1000.0; _cold = _cold or ms > 1000.0
		if ms > 100.0: slow.append("%s %.0f ms" % [", ".join(part.map(func(d: Dictionary) -> String: return "%s:%d" % [d.g.name, d.surface]).slice(0, 3)), ms])
		_done = minf(_done + part.size() * weight, _total)
		if not on: return false
		portion = clampi(portion * 2 if ms < QUICK_MS else (portion / 2 if ms > SLOW_MS else portion), 1, 8 if _cold else 64)
	return true

## Lets the worker threads compile what is new in the tree while the screen stays alive. The engine asks for the shaders of
## everything in the tree, seen or not. Meanwhile there is no 3D picture and no physics: lights and reflection probes would wait
## for every new thing they reach, and the physics engine for a free thread.
## `weight` is how much of the progress bar the wait fills.
func _compiled(weight := 0.0) -> bool:
	_sleep(true); var on := await _frame(); var fresh := _count() - _settled; _settled = _count(); var goal := minf(_done + weight, _total)
	if fresh > 0: on = await _queue_empty(true, fresh, INF, weight, on)
	_done = maxf(_done, goal); _sleep(false); return on
func _sleep(yes: bool) -> void: get_viewport().disable_3d = yes; PhysicsServer3D.set_active(not yes)

## A task of our own waits in the queue behind all the others. When it starts, one thread is free and the others still work on
## the last ones, which take about as long as their share of the queue did. False when the player has left.
func _queue_empty(urgent: bool, tasks: int, limit: float, weight := 0.0, on := true) -> bool:
	var began := Time.get_ticks_msec(); var id := WorkerThreadPool.add_task(Time.get_ticks_msec, urgent); var spent := 0.0; var from := _done
	while on and spent < limit and not WorkerThreadPool.is_task_completed(id):
		on = await _frame(); spent = (Time.get_ticks_msec() - began) / 1000.0; _done = minf(from + weight * (1.0 - exp(-spent * RATE / maxf(tasks, 1.0))), _total)
	var until := began + int(1000.0 * spent * (1.0 + minf(OS.get_processor_count() / maxf(tasks, 1.0), 1.0)))
	while on and Time.get_ticks_msec() < until: on = await _frame()
	if WorkerThreadPool.is_task_completed(id) or urgent: WorkerThreadPool.wait_for_task_completion(id)
	_cold = _cold or urgent and spent > 1.0; first_start = first_start or _cold; return on

## Things that move take their light from the baked light around them, with a shader variant that the engine asks for only when
## they are seen. So whatever waits to be shown is told that it lies in that light, and asks at once.
func _lend_light(nodes: Array) -> Array[RID]:
	var out: Array[RID] = []
	if not _lamp.is_valid(): return out
	for n: Node in nodes:
		for g: GeometryInstance3D in _geometry(n):
			if g.gi_mode != GeometryInstance3D.GI_MODE_DYNAMIC: continue             # walls and furniture have a place of their own in it, or none
			out.append(g.get_instance()); RenderingServer.instance_geometry_set_lightmap(g.get_instance(), _lamp, Rect2(0, 0, 1, 1), 0)
	return out
func _return_light(lit: Array[RID]) -> void:
	for g in lit: RenderingServer.instance_geometry_set_lightmap(g, RID(), Rect2(), 0)

## What was drawn first in a general version of its shader gets a faster one of its own afterwards, from threads of low priority.
## On a first start these still work for some ten seconds, and play would stutter.
func _calm() -> bool:
	var began := _elapsed(); var on := await _queue_empty(false, 60, CALM_LIMIT, _kinds * CALM); phases.calm = [snappedf(_elapsed() - began, 0.01), _variants()]; _done = _total; return on
## The same without a loading screen of our own: a building that is taken away waits for every shader of it that is still being compiled.
static func rest(tree: SceneTree) -> void:
	if not first_start: return
	var id := WorkerThreadPool.add_task(Time.get_ticks_msec, false); var until := Time.get_ticks_msec() + int(CALM_LIMIT * 1000.0)
	while Time.get_ticks_msec() < until and not WorkerThreadPool.is_task_completed(id): await tree.process_frame
	if WorkerThreadPool.is_task_completed(id): WorkerThreadPool.wait_for_task_completion(id)

## Removes whatever stands on the stage.
func _clear(nodes: Array) -> void:
	for n: Node in nodes:
		if not is_instance_valid(n) or n.get_parent() != _stage: continue
		if n is EnemyBody: (n as EnemyBody).recycle()
		else: n.queue_free()

## Draws one frame in which exactly these nodes are visible to the warm-up camera, in spite of walls, distance and switches.
func _expose(nodes: Array) -> bool:
	var before: Array[Dictionary] = []
	for n: Node in nodes:
		for g: GeometryInstance3D in (_geometry(n) if n.get_parent() == _stage else [n]):
			before.append({g = g, layers = g.layers, margin = g.extra_cull_margin, walls = g.ignore_occlusion_culling, far = g.visibility_range_end, near = g.visibility_range_begin, seen = g.visible})
			g.layers = g.layers | LAYER; g.extra_cull_margin = 16000.0; g.ignore_occlusion_culling = true; g.visibility_range_end = 0.0; g.visibility_range_begin = 0.0; g.visible = true
	var known := _count(); var on := await _frame(); late += _count() - known
	for b in before:
		if not is_instance_valid(b.g): continue
		var g: GeometryInstance3D = b.g; g.layers = b.layers; g.extra_cull_margin = b.margin; g.ignore_occlusion_culling = b.walls; g.visibility_range_end = b.far; g.visibility_range_begin = b.near; g.visible = b.seen
	return on

# ---------------------------------------------------------------- staying compiled
## A shader is thrown away with its last material, and that waits until the driver has finished with it. So one user of
## every shader stays: the shader itself, or a copy of a standard material without its textures.
func _keep_all(n: Node) -> void:
	if n is EnemyBody: return                      # figures keep their materials themselves
	for g: GeometryInstance3D in _geometry(n):
		_keep(g.material_override); _keep(g.material_overlay); var m := g as MeshInstance3D
		if m and m.mesh: for s in m.mesh.get_surface_count(): _keep(m.get_active_material(s))
		if g is GPUParticles3D: _keep((g as GPUParticles3D).process_material)
static func _keep(m: Material) -> void:
	if m == null: return
	if m is ShaderMaterial:                        # as a block: in one line the elif would belong to the inner if
		if (m as ShaderMaterial).shader: _hold[(m as ShaderMaterial).shader] = true
	elif m is BaseMaterial3D and m.get_meta(&"kept", 0) != m.get_instance_id():        # a duplicate inherits the mark, but may need another shader
		m.set_meta(&"kept", m.get_instance_id()); var b := (m as BaseMaterial3D).duplicate() as BaseMaterial3D; b.remove_meta(&"kept"); var k := PackedInt64Array()
		for t in BaseMaterial3D.TEXTURE_MAX: b.set_texture(t, null)
		for p in b.get_property_list():            # everything that can change the shader is a flag or a choice
			if p.usage & PROPERTY_USAGE_STORAGE and p.type in [TYPE_BOOL, TYPE_INT]: k.append(int(b.get(p.name)))
		b.get_rid(); _hold[hash(k)] = b                # the engine gives a material its shader only when somebody asks for its id

# ---------------------------------------------------------------- what only appears during play
func _put(n: Node3D, at := Vector3.ZERO) -> Node3D: _stage.add_child(n); n.position = at; return n
## A mesh with its materials; with `only` the other surfaces are plain, so that one frame waits for one material.
func _copy(m: MeshInstance3D, only := -1) -> MeshInstance3D:
	var c := MeshInstance3D.new(); c.name = m.name; c.mesh = m.mesh; c.material_override = m.material_override; c.material_overlay = m.material_overlay; c.cast_shadow = m.cast_shadow; c.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	for s in m.mesh.get_surface_count(): c.set_surface_override_material(s, _plain() if only >= 0 and s != only else (m.get_surface_override_material(s) if s < m.get_surface_override_material_count() else null))
	return c

## Weapons in hand, devices, glass, effects, supplies and every figure. Once per program run; what is made here stays
## compiled.
func extras(weapons: Array) -> bool:
	var began := _elapsed(); _phase = "extras"
	for act: Callable in (_acts(weapons) if not _extras_done else [_weapon.bind(weapons[0]), _weapon.bind(weapons[1])]):
		var t := Time.get_ticks_usec(); var nodes: Array = act.call(); var on := true
		for n: Node in nodes: _keep_all(n)
		var lit := _lend_light(nodes)
		if _cold: on = await _compiled()
		if on: on = await _expose(nodes)
		_return_light(lit); _clear(nodes); var ms := (Time.get_ticks_usec() - t) / 1000.0; _cold = _cold or ms > 1000.0
		if ms > 100.0: slow.append("%s %s %.0f ms" % [act.get_method(), act.get_bound_arguments().slice(0, 1), ms])
		if not _extras_done: _done = minf(_done + ACT, _total)
		if not on: return false
	phases.extras = [snappedf(_elapsed() - began, 0.01), _variants()]; _extras_done = true; return await _occlude() and (not _cold or await _calm())

func _acts(weapons: Array) -> Array:
	var out := [_effects, _glass, _supplies, _recovery_items]
	for u: StringName in WeaponUtilities.DEFS: out.append(_device.bind(u))
	for w: StringName in (weapons if not weapons.is_empty() else [&"", &""]): out.append(_weapon.bind(w))
	var rng := RandomNumberGenerator.new(); rng.seed = 1; var arms: Array = Game.weapons.keys(); arms.sort()
	for look in BodyLook.LOOKS.size(): out.append(_body.bind(look, arms[look % arms.size()], rng))
	return out

## Calls the emitters directly: Fx.impact and its relatives would also be heard.
func _effects() -> Array:
	var at := _stage.global_position; var p := Fx.particles
	if p == null: return []
	for k in 2: p.smoke(at, Vector3.UP, Color(0.5, 0.5, 0.5, 0.3), 0.1, 0.3, 0.3, 3.5, 0.0, k)
	p.chip(at, Vector3.UP, Color.GRAY, Vector3.ONE * 0.01, 0.3); p.spark(at, Vector3.UP, 1.0, 0.002, 0.3); p.drop(at, Vector3.UP, Color.DARK_RED, 0.004, 0.3); p.bit(at, Vector3.UP, 0.01, 0.3); Fx.decals.place(&"concrete", at, Vector3.UP, 0.2)
	var seen := []
	for g: GeometryInstance3D in _geometry(Fx):
		if g is MeshInstance3D and (g as MeshInstance3D).mesh: seen.append(_put(_copy(g)))
		elif g is GPUParticles3D: seen.append(g); g.layers = g.layers | LAYER; get_tree().create_timer(0.5, true, false, true).timeout.connect(func() -> void: g.layers = g.layers & ~LAYER)
	return seen

func _glass() -> Array:
	var f := Fracture.build(Vector2(0.4, 0.4), Vector2.ZERO, 0.008, 1); var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, f.arrays, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var out := []
	for path: String in ["res://shaders/glass_shards.gdshader", BreakableGlass.SHADER]:
		var mat := ShaderMaterial.new(); mat.shader = load(path); var n := MeshInstance3D.new(); n.material_override = mat; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var b := BoxMesh.new(); b.size = Vector3(0.4, 0.4, 0.008); n.mesh = m if out.is_empty() else b; out.append(_put(n, Vector3(out.size() * 0.6, 0, 0)))
	return out

func _supplies() -> Array:
	var out := []
	for kind: String in ["ammo", "medical", "utility"]: var n: Node3D = (load(MissionSupplies.PICKUP_SCENE) as PackedScene).instantiate(); n.set(&"kind", kind); out.append(_put(n, Vector3(out.size() * 0.4 - 0.4, 0, 0)))
	return out

func _recovery_items() -> Array:
	var out := []
	for kind: String in Recovery.PROMPTS: var n := Recovery.new(); n.what = kind; out.append(_put(n, Vector3(out.size() * 0.4 - 0.4, 0, 0)))
	return out

func _device(id: StringName) -> Array:
	var world := UtilityModels.make(id); var held := UtilityModels.make(id); var out := [_put(world, Vector3(-0.2, 0, 0)), _put(held, Vector3(0.2, 0, 0))]
	if id == &"dressing": var band := UtilityModels.band(); out.append(_put(band)); ViewShading.clip_safe(band)
	for m: MeshInstance3D in held.find_children("*", "MeshInstance3D", true, false): ViewShading.clip_safe(m)
	return out

## In the hands and, for a dropped magazine, in the world.
func _weapon(id: StringName) -> Array:
	var v := WeaponView.build(Game.weapons[id]); var out := [_put(v.root)]
	if v.part.has(&"Magazine"): out.append(_put(ViewShading.world_copy(v.part[&"Magazine"]), Vector3(0.3, 0, 0)))
	return out

func _body(look: int, weapon: StringName, rng: RandomNumberGenerator) -> Array:
	var b := EnemyBody.obtain(); _put(b, Vector3(0, -1.5, -0.4)); b.build(look, &"cautious", weapon, rng); return [b]
