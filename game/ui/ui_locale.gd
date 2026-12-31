class_name UiLocale
extends RefCounted
## Merges every res://locale/*.csv fragment (columns: keys, en, zh_TW) into the TranslationServer.
## Reads the raw CSV when it is present; falls back to the imported .translation files in an export.
const DIR := "res://locale"
const LOCALES: Array[String] = ["en", "zh_TW"]
static var keys := {}                 ## key -> fragment that defined it
static var problems := PackedStringArray()
static var _loaded := false

static func ensure() -> void:
	if not _loaded: reload()

static func reload() -> void:
	_loaded = true; keys.clear(); problems.clear()
	var out: Array[Translation] = []
	for l in LOCALES:
		var t := Translation.new(); t.locale = l; out.append(t)
	var files := DirAccess.get_files_at(DIR); var csv := {}
	for f in files:
		if f.get_extension() == "csv": csv[f.get_basename()] = true; _read(f, out)
	for f in files:
		var n := f.trim_suffix(".remap")
		if n.get_extension() == "translation" and not csv.has(n.get_basename().get_basename()):
			var t := load(DIR.path_join(n)) as Translation
			if t: TranslationServer.add_translation(t)
			else: problems.append("%s could not be loaded" % n)
	for t in out:
		if t.get_message_count() > 0: TranslationServer.add_translation(t)
	for p in problems: push_warning("Locale: " + p)
	if keys.is_empty() and csv.is_empty() and TranslationServer.get_loaded_locales().is_empty(): push_error("Locale: no text found in " + DIR)

static func _read(file: String, out: Array[Translation]) -> void:
	var f := FileAccess.open(DIR.path_join(file), FileAccess.READ)
	if f == null: problems.append("%s: %s" % [file, error_string(FileAccess.get_open_error())]); return
	var head := f.get_csv_line(); var col: Array[int] = []
	for l in LOCALES: col.append(head.find(l))
	if head.is_empty() or col.has(-1): problems.append("%s: the first row must be keys,en,zh_TW" % file); return
	while not f.eof_reached():
		var row := f.get_csv_line(); var key := row[0].strip_edges()
		if key == "" or key.begins_with("#"): continue
		if keys.has(key): problems.append("%s: %s is already defined in %s" % [file, key, keys[key]]); continue
		keys[key] = file
		for i in LOCALES.size():
			var text := row[col[i]] if col[i] < row.size() else ""
			if text == "": problems.append("%s: %s has no %s text" % [file, key, LOCALES[i]]); text = key
			out[i].add_message(key, text.c_unescape())
