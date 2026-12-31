extends "res://qa/tools/ui_kit.gd"
## Leaves the preset measurement in each of its phases (the level is loading, the materials are being prepared, a preset
## is being measured) and checks that settings, reflection probes and the menu stage are back every time; then starts it
## again at once and lets it finish. tools/gd tool -w -t 200 res://qa/tools/ui_leave.gd
func run() -> void:
	stay_visible(false); main = Node.new(); add_child(main); Game.world = Node3D.new(); main.add_child(Game.world); ui = UiRoot.new(); ui.layer = 10; main.add_child(ui); await frames(3)
	Game.world.add_child((load(Game.MENU_SCENE) as PackedScene).instantiate()); await frames(260)
	Settings.set_value(&"graphics/preset", "medium"); Settings.set_value(&"graphics/fps_limit", "60"); await frames(4); ui.open(&"settings", {tab = &"graphics"}); await frames(3)
	var before := str(Settings.get(&"_values")); var probes := _probes(); var eye := get_viewport().get_camera_3d(); var bad := 0
	for phase: String in ["loading", "preparing", "measuring", "loading"]:
		ui.open(&"benchmark"); var until := Time.get_ticks_msec() + 60000
		while not _reached(phase) and Time.get_ticks_msec() < until: await frames(1)
		var seen := _reached(phase); ui.screen.on_back(); await frames(40)
		var same := str(Settings.get(&"_values")) == before; var ok := seen and same and _probes() == probes and Game.world.get_child_count() == 1 and get_viewport().get_camera_3d() == eye and ui.screen_id == &"settings"
		print("LEAVE while %-10s reached %s, settings %s, probes %d of %d, children of the world %d, camera %s, screen %s: %s" % [phase, seen, "as before" if same else "CHANGED", _probes(), probes, Game.world.get_child_count(), "of the menu" if get_viewport().get_camera_3d() == eye else "WRONG", ui.screen_id, "ok" if ok else "FAULT"]); bad += int(not ok)
	ui.open(&"benchmark"); var end := Time.get_ticks_msec() + 120000          # while the last load that nobody waits for may still be running
	while str(ui.screen.state.get("best", "")) == "" and Time.get_ticks_msec() < end: await frames(1)
	var best: String = ui.screen.state.get("best", ""); print("LEAVE then finished: %s, results %d, probes %d of %d, children of the world %d" % [best, (ui.screen.state.get("results", {}) as Dictionary).size(), _probes(), probes, Game.world.get_child_count()]); bad += int(best == "" or _probes() != probes)
	set_meta(&"exit_code", 1 if bad else 0)

func _reached(phase: String) -> bool:
	var p: Dictionary = ui.screen.get(&"_prep")
	match phase:
		"loading": return p.on and not p.loaded
		"preparing": return p.on and p.loaded and not p.ready and p.share > 0.4
	return bool(ui.screen.get(&"_measuring"))
func _probes() -> int: return Game.world.find_children("*", "ReflectionProbe", true, false).size()
