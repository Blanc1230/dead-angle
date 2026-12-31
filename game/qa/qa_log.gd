class_name QALog
extends Logger
## Counts engine and script errors while a test runs, with the first place each one came from.
var _lock := Mutex.new()
var errors: Array[Dictionary] = []
var warnings: Array[Dictionary] = []
var notes: Array[Dictionary] = []        ## complaints of the renderer stand-in that only exists without a window
func _log_error(function: String, file: String, line: int, code: String, rationale: String, _notify: bool, type: int, traces: Array[ScriptBacktrace]) -> void:
	var where := "%s:%d" % [file, line]
	for t in traces:
		if t.get_frame_count() > 0: where = "%s:%d" % [t.get_frame_file(0), t.get_frame_line(0)]; break
	var text := rationale if rationale != "" else code
	_lock.lock()
	var list := warnings if type == ERROR_TYPE_WARNING else (notes if file.contains("rendering/dummy/") else errors); var known := false
	for e in list:
		if e.text == text and e.where == where: e.count += 1; known = true; break
	if not known and list.size() < 200: list.append({text = text, where = where, function = function, count = 1, script = type == ERROR_TYPE_SCRIPT})
	_lock.unlock()
## Everything since the last call.
func take_errors() -> Array[Dictionary]:
	_lock.lock(); var out := errors; errors = []; _lock.unlock(); return out
func take_notes() -> Array[Dictionary]:
	_lock.lock(); var out := notes; notes = []; _lock.unlock(); return out
func take_warnings() -> Array[Dictionary]:
	_lock.lock(); var out := warnings; warnings = []; _lock.unlock(); return out
