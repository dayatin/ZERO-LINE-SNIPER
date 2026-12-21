class_name SimulationScheduler
extends RefCounted

## Unified Priority-Tiered Frame-Budgeted Simulation Scheduler (Subphase P31.7).
## Coordinates staggered ticks for AI, wildlife, traffic, and decal-decay subsystems
## with strict accumulated delta conservation and per-frame CPU budget telemetry.

enum Priority {
	CRITICAL = 0, # Runs every step (ballistics, player input, camera)
	STANDARD = 1, # Runs on fixed interval (tactical AI, squad coordinator, traffic)
	LOW = 2,      # Runs round-robin within per-frame ms budget (wildlife, forensic decay)
}

class ScheduledTask extends RefCounted:
	var id: StringName = &""
	var priority: int = Priority.STANDARD
	var interval_s: float = 0.05
	var callback: Callable = Callable()
	var accum_s: float = 0.0
	var runs: int = 0
	var last_cost_ms: float = 0.0

var tasks: Array[ScheduledTask] = []
var max_low_tasks_per_step: int = 2
var max_step_budget_ms: float = 2.0
var total_steps: int = 0
var total_executions: int = 0
var total_deferred: int = 0
var last_step_ms: float = 0.0
var _low_cursor: int = 0


func register_task(task_id: StringName, callback: Callable, priority: int = Priority.STANDARD, interval_s: float = 0.05) -> void:
	unregister_task(task_id)
	var t := ScheduledTask.new()
	t.id = task_id
	t.callback = callback
	t.priority = clampi(priority, Priority.CRITICAL, Priority.LOW)
	t.interval_s = maxf(interval_s, 0.0)
	tasks.append(t)


func unregister_task(task_id: StringName) -> void:
	for i: int in range(tasks.size() - 1, -1, -1):
		if tasks[i].id == task_id:
			tasks.remove_at(i)


func step(delta_s: float) -> Dictionary:
	var dt: float = maxf(delta_s, 0.0)
	var t0: int = Time.get_ticks_usec()
	total_steps += 1
	var ran_now: int = 0
	var deferred_now: int = 0
	var low_candidates: Array[ScheduledTask] = []

	for task: ScheduledTask in tasks:
		task.accum_s += dt
		if task.priority == Priority.CRITICAL:
			_exec_task(task)
			ran_now += 1
		elif task.priority == Priority.STANDARD:
			if task.accum_s >= task.interval_s:
				_exec_task(task)
				ran_now += 1
		else:
			if task.accum_s >= task.interval_s:
				low_candidates.append(task)

	# Round-robin budget-capped execution for LOW priority tasks
	var low_ran: int = 0
	var cand_cnt: int = low_candidates.size()
	if cand_cnt > 0:
		var start_idx: int = posmod(_low_cursor, cand_cnt)
		for offset: int in range(cand_cnt):
			var task: ScheduledTask = low_candidates[(start_idx + offset) % cand_cnt]
			var elapsed_ms: float = float(Time.get_ticks_usec() - t0) * 0.001
			if low_ran >= maxi(max_low_tasks_per_step, 1) or (elapsed_ms >= max_step_budget_ms and low_ran > 0):
				deferred_now += 1
				continue
			_exec_task(task)
			ran_now += 1
			low_ran += 1
		_low_cursor = (start_idx + maxi(low_ran, 1)) % cand_cnt

	total_deferred += deferred_now
	last_step_ms = float(Time.get_ticks_usec() - t0) * 0.001
	return {
		"ran": ran_now,
		"deferred": deferred_now,
		"step_ms": snappedf(last_step_ms, 0.001),
	}


func _exec_task(task: ScheduledTask) -> void:
	var dt_arg: float = task.accum_s
	task.accum_s = 0.0
	var t0: int = Time.get_ticks_usec()
	if task.callback.is_valid():
		task.callback.call(dt_arg)
	task.last_cost_ms = float(Time.get_ticks_usec() - t0) * 0.001
	task.runs += 1
	total_executions += 1


func get_scheduler_telemetry() -> Dictionary:
	return {
		"tasks": tasks.size(),
		"total_steps": total_steps,
		"total_executions": total_executions,
		"total_deferred": total_deferred,
		"last_step_ms": snappedf(last_step_ms, 0.001),
		"max_step_budget_ms": max_step_budget_ms,
	}
