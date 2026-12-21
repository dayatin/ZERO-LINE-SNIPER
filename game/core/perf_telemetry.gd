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


static func compute_low_fps_from_ms(samples_ms: Array[float], fraction: float) -> float:
	if samples_ms.is_empty():
		return 0.0
	var sorted: Array[float] = samples_ms.duplicate()
	sorted.sort()
	var n: int = sorted.size()
	var slow_count: int = clampi(int(ceil(float(n) * clampf(fraction, 0.0001, 1.0))), 1, n)
	var sum_ms: float = 0.0
	for i: int in range(n - slow_count, n):
		sum_ms += maxf(sorted[i], 0.001)
	var avg_slow_ms: float = sum_ms / float(slow_count)
	return 1000.0 / maxf(avg_slow_ms, 0.001)


func get_one_percent_low_fps() -> float:
	return compute_low_fps_from_ms(_frame_times_ms, 0.01)


func get_point_one_percent_low_fps() -> float:
	return compute_low_fps_from_ms(_frame_times_ms, 0.001)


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
		"one_percent_low_fps": snappedf(get_one_percent_low_fps(), 0.1),
		"point_one_percent_low_fps": snappedf(get_point_one_percent_low_fps(), 0.1),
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
