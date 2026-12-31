extends Node
## What the game offers and says on a machine that is not a Mac.  tools/gd tool res://qa/tools/ui_pc_test.gd --like-pc
var bad := 0
func run() -> void:
	ok(not Settings.on_mac, "the argument --like-pc is there")
	for k: StringName in Settings.DEFS:
		if Settings.DEFS[k].t != "enum": continue
		var list := Settings.choices(k); ok(not list.is_empty() and not list.any(func(v: String) -> bool: return v.begins_with("metalfx")), "choices of %s" % k)
		ok(str(Settings.home(k)) in list, "%s starts with something that can be chosen: %s" % [k, Settings.home(k)])
	for p: String in Settings.PRESETS:
		Settings.set_value(&"graphics/preset", "custom"); Settings.set_value(&"graphics/preset", p); var u: String = Settings.get_value(&"graphics/upscaler")
		ok(u in ["fsr1", "fsr2"] and Settings.get_value(&"graphics/preset") == p, "preset %s enlarges with %s and stays a preset" % [p, u])
	Settings.reset_to_defaults(); ok(Settings.get_value(&"graphics/upscaler") == "fsr2", "after a reset: %s" % Settings.get_value(&"graphics/upscaler"))
	UiLocale.ensure(); var seen := 0
	for l in UiLocale.LOCALES:
		TranslationServer.set_locale(l)
		for k: String in UiLocale.keys:
			if k.begins_with("OPT_METALFX"): continue
			var t := tr(k); seen += 1
			for w: String in ["Mac", "Apple", "MetalFX", "Cmd", "Finder"]: if t.contains(w): ok(false, "%s in %s says %s: %s" % [k, l, w, t.left(90)])
	print("PASS  %d texts read" % seen); print("RESULT failures=%d" % bad)

func ok(good: bool, what: String) -> void: print("PASS  " if good else "FAIL  ", what); bad += int(not good)
