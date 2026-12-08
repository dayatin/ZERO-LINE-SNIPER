class_name AiCognitiveStateMachine
extends RefCounted

## 7-State GDD Cognitive State Machine with Hysteresis & Dwell Control (Stage 5.3).
## States: UNAWARE -> CURIOUS -> INVESTIGATING -> ALERTED_SEARCHING -> COMBAT -> SUPPRESSED -> RETREATING.

enum State {
	UNAWARE = 0,
	CURIOUS = 1,
	INVESTIGATING = 2,
	ALERTED_SEARCHING = 3,
	COMBAT = 4,
	SUPPRESSED = 5,
	RETREATING = 6,
}

const STATE_NAMES := [
	"Unaware",
	"Curious",
	"Investigating",
	"Alerted/Searching",
	"Combat",
	"Suppressed/Pinned",
	"Retreating/Regrouping",
]

const MIN_DWELL_S := 0.25

var current_state: State = State.UNAWARE
var state_time_s: float = 0.0
var npc_id: String = "npc_0"
var last_transition_reason: String = ""


func get_state_name(st: State = current_state) -> String:
	return STATE_NAMES[int(st)]


func reset() -> void:
	current_state = State.UNAWARE
	state_time_s = 0.0
	last_transition_reason = ""


func force_state(new_state: State, reason: String) -> void:
	if new_state == current_state:
		return
	var prev_name: String = get_state_name(current_state)
	current_state = new_state
	state_time_s = 0.0
	last_transition_reason = reason
	if EventBus != null:
		EventBus.ai_state_changed.emit(npc_id, prev_name, get_state_name(new_state), reason)


func evaluate_transitions(
	delta_s: float,
	mem: AiMemoryBlackboard,
	vision_awareness: float,
	has_los: bool
) -> State:
	state_time_s += delta_s
	if mem == null:
		return current_state

	# Priority 1: Critical morale collapse -> RETREATING (with hysteresis rally exit)
	if current_state == State.RETREATING:
		if state_time_s >= 1.5 and mem.morale >= 0.48:
			var next_st: State = State.ALERTED_SEARCHING if (mem.has_known_player_pos or mem.has_investigate_target) else State.UNAWARE
			force_state(next_st, "morale_rallied")
		return current_state

	if mem.morale <= 0.22:
		force_state(State.RETREATING, "low_morale")
		return current_state

	# Priority 2: Heavy ballistic suppression -> SUPPRESSED (seek hard cover!)
	if mem.suppression_level >= 0.65:
		if current_state != State.SUPPRESSED:
			force_state(State.SUPPRESSED, "suppressive_fire")
		return current_state

	# Priority 3: Direct visual contact or tight acoustic triangulation -> COMBAT
	var triangulated_lock: bool = mem.has_known_player_pos and mem.last_bearing_cone_deg <= 16.0 and mem.time_since_contact_s < 8.0
	if (has_los and vision_awareness >= 0.85) or triangulated_lock:
		if current_state != State.COMBAT:
			force_state(State.COMBAT, "visual_or_triangulated_lock" if triangulated_lock else "visual_acquire")
		return current_state

	# Minimum dwell window to prevent rapid chatter on soft de-escalations
	if state_time_s < MIN_DWELL_S:
		return current_state

	# Recovery out of COMBAT / SUPPRESSED when contact is broken or suppression decays
	if current_state == State.SUPPRESSED and mem.suppression_level < 0.35:
		if mem.has_known_player_pos and mem.belief_confidence > 0.25:
			force_state(State.ALERTED_SEARCHING if not has_los else State.COMBAT, "suppression_cleared")
		else:
			force_state(State.ALERTED_SEARCHING, "suppression_cleared")
		return current_state

	if current_state == State.COMBAT and not has_los and mem.time_since_contact_s > 6.0:
		force_state(State.ALERTED_SEARCHING, "lost_contact")
		return current_state

	# Suspicion escalation: UNAWARE -> CURIOUS -> INVESTIGATING -> ALERTED_SEARCHING
	if mem.suspicion >= 0.52 or vision_awareness >= 0.55:
		if current_state in [State.UNAWARE, State.CURIOUS] and mem.has_investigate_target:
			force_state(State.INVESTIGATING, "suspicion_investigate")
		return current_state

	if mem.suspicion >= 0.22 or vision_awareness >= 0.22:
		if current_state == State.UNAWARE:
			force_state(State.CURIOUS, "stimulus_glimpse")
		return current_state

	# Cool-down path back to UNAWARE once suspicion & belief fade
	if current_state in [State.CURIOUS, State.INVESTIGATING, State.ALERTED_SEARCHING]:
		if mem.suspicion <= 0.08 and mem.belief_confidence <= 0.05 and state_time_s > 3.0:
			force_state(State.UNAWARE, "all_clear")

	return current_state
