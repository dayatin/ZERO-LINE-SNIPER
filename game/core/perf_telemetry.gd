class_name PerfTelemetry
extends RefCounted

## Rolling frame-time & memory telemetry collector feeding adaptive quality hysteresis
## and automated performance assertions.

const MAX_SAMPLES := 180

var _frame_times_ms: Array[float] = []
var _total_frames: int = 0


func record_frame(delta_s: float) -> void:
	var ms: float = clampf(delta_s * 1000.0, 0.1, 1000.0)
	_frame_times_ms.append(ms)
	if _frame_times_ms.size() > MAX_SAMPLES:
		_frame_times_ms.pop_front()
	_total_frames += 1


func get_p95_frame_ms() -> float:
	if _frame_times_ms.is_empty():
		return 0.0
	var sorted: Array[float] = _frame_times_ms.duplicate()
	sorted.sort()
	var idx: int = clampi(int(float(sorted.size()) * 0.95), 0, sorted.size() - 1)
	return sorted[idx]


func get_p99_frame_ms() -> float:
	if _frame_times_ms.is_empty():
		return 0.0
	var sorted: Array[float] = _frame_times_ms.duplicate()
	sorted.sort()
	var idx: int = clampi(int(float(sorted.size()) * 0.99), 0, sorted.size() - 1)
	return sorted[idx]


func get_avg_frame_ms() -> float:
	if _frame_times_ms.is_empty():
		return 0.0
	var total: float = 0.0
	for v: float in _frame_times_ms:
		total += v
	return total / float(_frame_times_ms.size())


func get_snapshot() -> Dictionary:
	var avg_ms: float = get_avg_frame_ms()
	return {
		"frames_total": _total_frames,
		"window_samples": _frame_times_ms.size(),
		"avg_fps": snappedf(1000.0 / maxf(avg_ms, 0.001), 0.1) if avg_ms > 0.0 else 0.0,
		"avg_frame_ms": snappedf(avg_ms, 0.01),
		"p95_frame_ms": snappedf(get_p95_frame_ms(), 0.01),
		"p99_frame_ms": snappedf(get_p99_frame_ms(), 0.01),
		"static_ram_mb": snappedf(float(OS.get_static_memory_usage()) / (1024.0 * 1024.0), 0.1),
		"peak_ram_mb": snappedf(float(OS.get_static_memory_peak_usage()) / (1024.0 * 1024.0), 0.1),
		"video_mem_mb": snappedf(float(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / (1024.0 * 1024.0), 0.1),
		"object_count": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
	}


func reset() -> void:
	_frame_times_ms.clear()
	_total_frames = 0
