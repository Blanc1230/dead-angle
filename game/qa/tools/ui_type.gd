extends Node
## Line boxes of every type role in both languages, and the characters that no interface font contains.
## tools/gd tool res://qa/tools/ui_type.gd
func run() -> void:
	UiLocale.ensure(); var bad := 0; var boxes := {}
	for lang: String in ["en", "zh_TW"]:
		TranslationServer.set_locale(lang); UiStyle.refresh(Vector2(1920, 1080))
		for role: StringName in UiStyle.ROLES:
			var f := UiStyle.font_of(role); var s := UiStyle.size_of(role); var out := PackedStringArray()
			for t: String in ["Hxg", "私邸", "23:40 私邸"]:
				var l := TextLine.new(); l.add_string(t, f, s); out.append("%.2f+%.2f" % [l.get_line_ascent() / s, l.get_line_descent() / s])
			print("TYPE %s %s %d: %s" % [lang, role, s, "  ".join(out)]); boxes["%s %s" % [lang, role]] = out
	var seen := {}
	for l: String in ["en", "zh_TW"]:
		TranslationServer.set_locale(l); UiStyle.refresh(Vector2(1920, 1080)); var sans := UiStyle.font_of(&"Body"); var mono := UiStyle.font_of(&"Data")
		for k: String in UiLocale.keys:
			var t := String(tr(StringName(k)))
			for i in t.length():
				var c := t.unicode_at(i)
				if c < 32 or seen.has([l, c]): continue
				seen[[l, c]] = true
				for f: Font in [sans, mono]: if not f.has_char(c): bad += 1; print("TYPE no glyph %s U+%04X in %s (%s)" % [char(c), c, k, l])
	print("TYPE characters %d, without a glyph %d" % [seen.size(), bad]); set_meta(&"exit_code", 1 if bad else 0)
