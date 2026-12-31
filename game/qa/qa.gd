extends Node
## Automated test driver, active only with a --qa=... user argument. OWNER: qa.
## Suites live in qa/suites/<name>.gd and print one line "QA_RESULT {json}" per case.
var args: Dictionary = {}
var watch: QALog
func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var p := a.trim_prefix("--").split("=", true, 1); args[p[0]] = p[1] if p.size() > 1 else "true"
	if is_active(): watch = QALog.new(); OS.add_logger(watch)
func _exit_tree() -> void:
	if watch: OS.remove_logger(watch)
func is_active() -> bool: return args.has("qa")
func arg(key: String, fallback: String) -> String: return args.get(key, fallback)
func number(key: String, fallback: float) -> float: return str(args[key]).to_float() if args.has(key) else fallback

func start() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var path := "res://qa/suites/%s.gd" % args.qa
	if not ResourceLoader.exists(path): _give_up("unknown suite '%s'" % args.qa); return
	var script := load(path) as GDScript
	if script == null or not script.can_instantiate(): _give_up("suite '%s' does not compile" % args.qa); return
	Engine.time_scale = clampf(number("speed", 1.0), 0.1, 16.0)
	Engine.max_physics_steps_per_frame = maxi(8, ceili(8.0 * Engine.time_scale))
	# macOS stops drawing a covered window: pictures would hang and recordings lose frames
	if DisplayServer.get_name() != "headless": DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true)
	seed(int(number("seed", 1.0)))      # global random numbers (effects, ambience) repeat as well
	var suite: QASuite = script.new(); suite.name = "Suite"; add_child(suite)
	await get_tree().process_frame
	await suite.run()
	print("QA_DONE cases=%d failed=%d" % [suite.cases, suite.failed])
	Engine.time_scale = 1.0
	Game.quit(1 if suite.failed > 0 or suite.cases == 0 else 0)

func _give_up(why: String) -> void:
	print("QA_RESULT ", JSON.stringify({suite = args.qa, status = "fail", reason = why})); get_tree().quit(2)
