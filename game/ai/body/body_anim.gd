extends RefCounted
## The AnimationTree: idles and postures, and three gait spaces (calm, alert, low) that all run on one explicit phase.
const CALM := [&"idle_a", &"idle_b", &"idle_c", &"idle_d"]
const POSES := [&"idle_a", &"idle_b", &"idle_c", &"idle_d", &"ready", &"low", &"sit", &"sit_b", &"lean"]
static var _root: AnimationNodeBlendTree
var tree := AnimationTree.new()
var skel: Skeleton3D
var phase := 0.0
var gait := 0.0            ## 0 standing .. 1 walking
var alert := 0.0
var low := 0.0
var stride := Vector3.ZERO ## metres per cycle of the blended gait, body space
var rate := 0.0            ## cycles per second
var idle: StringName = &"idle_a"
var sitting: StringName = &"sit"
var scale := 1.0
var shorten := 1.0         ## stride factor, below 1 on stairs
var _pose: StringName = &""
var _a0 := 0; var _a1 := 0
var _was := false
static func _clip(n: StringName) -> AnimationNodeAnimation: var a := AnimationNodeAnimation.new(); a.animation = n; return a
static func _space(centre: StringName, rings: Array, run: StringName = &"") -> AnimationNodeBlendSpace2D:
	## rings: list of [front, right, back, left] clip names, inner ring first; run: a third step straight ahead
	var s := AnimationNodeBlendSpace2D.new(); s.auto_triangles = false; s.min_space = Vector2(-4, -6); s.max_space = Vector2(4, 4); s.add_blend_point(_clip(centre), Vector2.ZERO, -1, &"c")
	for r in rings.size():
		for k in 4: var n: StringName = rings[r][k]; var i: Dictionary = BodyRig.info[n]; var v: Vector3 = i.stride / i.T; s.add_blend_point(_clip(n), Vector2(v.x, v.z), -1, StringName("%d_%d" % [r, k]))
	for r in rings.size():
		for k in 4:
			var j := (k + 1) % 4; var a := 1 + r * 4 + k; var b := 1 + r * 4 + j
			if r == 0: s.add_triangle(0, a, b)
			else: s.add_triangle(a - 4, a, b); s.add_triangle(a - 4, b, b - 4)
	if run != &"": var i: Dictionary = BodyRig.info[run]; s.add_blend_point(_clip(run), Vector2(0, i.stride.z / i.T), -1, &"run"); s.add_triangle(5, 9, 6); s.add_triangle(5, 8, 9)
	return s
static func _build() -> AnimationNodeBlendTree:
	var t := AnimationNodeBlendTree.new(); var tr := AnimationNodeTransition.new(); tr.xfade_time = 0.55; var c := Curve.new(); c.add_point(Vector2(0, 0)); c.add_point(Vector2(1, 1)); tr.xfade_curve = c
	for p: StringName in POSES: tr.add_input(p)
	t.add_node(&"post", tr)
	for i in POSES.size(): tr.set_input_reset(i, false); t.add_node(POSES[i], _clip(POSES[i])); t.connect_node(&"post", i, POSES[i])
	t.add_node(&"ispeed", AnimationNodeTimeScale.new()); t.connect_node(&"ispeed", 0, &"post")
	t.add_node(&"g_calm", _space(&"still", [[&"calm_f", &"calm_r", &"calm_b", &"calm_l"], [&"calm_f2", &"walk_r2", &"walk_b2", &"walk_l2"]], &"run_f"))
	t.add_node(&"g_alert", _space(&"still_ready", [[&"walk_f", &"walk_r", &"walk_b", &"walk_l"], [&"walk_f2", &"walk_r2", &"walk_b2", &"walk_l2"]], &"run_f"))
	t.add_node(&"g_low", _space(&"still_low", [[&"low_f", &"low_r", &"low_b", &"low_l"], [&"low_f2", &"low_r2", &"low_b2", &"low_l2"]]))
	for n: Array in [[&"mix_alert", &"g_calm", &"g_alert"], [&"mix_low", &"mix_alert", &"g_low"]]: t.add_node(n[0], AnimationNodeBlend2.new()); t.connect_node(n[0], 0, n[1]); t.connect_node(n[0], 1, n[2])
	t.add_node(&"seek", AnimationNodeTimeSeek.new()); t.connect_node(&"seek", 0, &"mix_low"); t.add_node(&"move", AnimationNodeBlend2.new()); t.connect_node(&"move", 0, &"ispeed"); t.connect_node(&"move", 1, &"seek"); t.connect_node(&"output", 0, &"move"); return t
func setup(owner: Node3D, s: Skeleton3D) -> void:
	skel = s; _a0 = s.find_bone(&"aux0"); _a1 = s.find_bone(&"aux1")
	if _root == null: _root = _build()
	tree.name = "Tree"; tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL; tree.add_animation_library(&"", BodyRig.clips); tree.tree_root = _root; owner.add_child(tree); tree.root_node = tree.get_path_to(owner); tree.active = true
func reset(rng: RandomNumberGenerator, first: StringName) -> void:
	idle = CALM[rng.randi() % 4]; sitting = [&"sit", &"sit_b"][rng.randi() % 2]; phase = rng.randf(); gait = 0.0; rate = 0.0; stride = Vector3.ZERO; alert = 0.0; low = 1.0 if first == &"crouch" else 0.0; _was = false; _pose = &""
	tree.set(&"parameters/ispeed/scale", rng.randf_range(0.86, 1.14)); _posture(first); tree.advance(0.0); tree.advance(0.6); tree.advance(rng.randf_range(0.0, 20.0))
func _posture(stance: StringName) -> void:
	var p := idle
	match stance:
		&"sit": p = sitting
		&"lean": p = &"lean" if alert < 0.5 else &"ready"
		&"crouch": p = &"low"
		_: p = &"ready" if alert > 0.5 else idle
	if p != _pose: _pose = p; tree.set(&"parameters/post/transition_request", String(p))
func contacts() -> Vector3: return skel.get_bone_pose_position(_a0)
## v: smoothed velocity in body space (x right, z back). want_alert 0..1.
func drive(dt: float, v: Vector3, stance: StringName, want_alert: float, begin_phase: Callable) -> void:
	var speed := Vector2(v.x, v.z).length() / scale; var moving := speed > (0.10 if _was else 0.16)
	if moving and not _was and gait < 0.3: phase = begin_phase.call()
	_was = moving; gait = move_toward(gait, 1.0 if moving else 0.0, dt * (7.0 if moving else 5.0)); alert = move_toward(alert, want_alert, dt * 3.2); low = move_toward(low, 1.0 if stance == &"crouch" else 0.0, dt * 3.4); _posture(stance)
	if gait > 0.0:
		var S := skel.get_bone_pose_position(_a1); var length := Vector2(S.x, S.z).length() / maxf(gait, 0.05) * shorten; var natural := skel.get_bone_pose_position(_a0).z / maxf(gait, 0.05); natural = clampf(natural, 0.6, 1.9)
		var want := natural if length < 0.08 else speed / length; rate = lerpf(rate, clampf(want, natural * 0.45, natural * 1.75), 1.0 - exp(-dt * 14.0)) if rate > 0.0 else natural; phase = fposmod(phase + rate * dt, 1.0)
		var p := Vector2(v.x, v.z) / scale
		if p.length() < 0.2: p = p.normalized() * 0.2
		tree.set(&"parameters/g_calm/blend_position", p); tree.set(&"parameters/g_alert/blend_position", p); tree.set(&"parameters/g_low/blend_position", p); tree.set(&"parameters/mix_alert/blend_amount", alert); tree.set(&"parameters/mix_low/blend_amount", low); tree.set(&"parameters/seek/seek_request", phase)
	else: rate = 0.0
	tree.set(&"parameters/move/blend_amount", smoothstep(0.0, 1.0, gait)); tree.advance(dt)
