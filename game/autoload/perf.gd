extends Node
## Rolling frame statistics from the engine's own timers. Used by the FPS readout, the first-run
## preset recommendation and the measured performance report.
const WINDOW := 1200
var frame_ms := PackedFloat32Array()
var gpu_ms := PackedFloat32Array()
var cpu_ms := PackedFloat32Array()
var recording := false
var _last := 0
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() != "headless": RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
func begin() -> void:
	frame_ms.clear(); gpu_ms.clear(); cpu_ms.clear(); recording = true; _last = 0
func _process(_d: float) -> void:
	var now := Time.get_ticks_usec(); var dt := (now - _last) / 1000.0; var first := _last == 0; _last = now
	if first: return
	var v := get_viewport().get_viewport_rid()
	if not recording and frame_ms.size() >= WINDOW:
		frame_ms = frame_ms.slice(WINDOW / 2); gpu_ms = gpu_ms.slice(WINDOW / 2); cpu_ms = cpu_ms.slice(WINDOW / 2)
	frame_ms.append(dt); gpu_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(v))
	cpu_ms.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
func finish() -> Dictionary:
	recording = false; return summary()
func summary() -> Dictionary:
	if frame_ms.is_empty(): return {}
	var s := frame_ms.duplicate(); s.sort(); var n := s.size(); var total := 0.0
	for f in s: total += f
	var worst := s.slice(int(n * 0.99)); var w := 0.0
	for f in worst: w += f
	var hitches := 0; var median: float = s[n / 2]
	for f in s: hitches += int(f > maxf(median * 2.5, 33.4))
	return {frames = n, seconds = total / 1000.0, avg_fps = 1000.0 * n / total, low1_fps = 1000.0 * worst.size() / w, median_ms = median, p99_ms = s[int(n * 0.99)], max_ms = s[n - 1], hitches = hitches,
		gpu_ms = _mean(gpu_ms), cpu_ms = _mean(cpu_ms), video_mb = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, static_mb = Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		draw_calls = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), primitives = Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), nodes = Performance.get_monitor(Performance.OBJECT_NODE_COUNT), orphans = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)}
func _mean(a: PackedFloat32Array) -> float:
	var t := 0.0
	for x in a: t += x
	return t / maxi(a.size(), 1)
