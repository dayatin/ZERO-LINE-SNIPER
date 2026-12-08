class_name LifecycleAdapter
extends RefCounted

## OS lifecycle state machine handling suspend/resume, focus loss, close requests,
## and memory-pressure notifications cleanly across all 5 platforms (REQ-XPL-004).

enum State {
	ACTIVE = 0,
	UNFOCUSED = 1,
	BACKGROUNDED = 2,
	TERMINATING = 3,
}

var current_state: State = State.ACTIVE
var audio_muted: bool = false
var simulation_paused: bool = false
var last_memory_pressure_level: int = 0


func handle_notification(what: int) -> String:
	match what:
		MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT:
			current_state = State.UNFOCUSED
			simulation_paused = true
			return "unfocused"
		MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN:
			current_state = State.ACTIVE
			simulation_paused = false
			audio_muted = false
			return "active"
		MainLoop.NOTIFICATION_APPLICATION_PAUSED:
			current_state = State.BACKGROUNDED
			simulation_paused = true
			audio_muted = true
			return "backgrounded"
		MainLoop.NOTIFICATION_APPLICATION_RESUMED:
			current_state = State.ACTIVE
			simulation_paused = false
			audio_muted = false
			return "resumed"
		Node.NOTIFICATION_WM_CLOSE_REQUEST:
			current_state = State.TERMINATING
			simulation_paused = true
			return "terminating"
	return ""


func handle_memory_pressure(level: int) -> void:
	last_memory_pressure_level = maxi(level, 0)
