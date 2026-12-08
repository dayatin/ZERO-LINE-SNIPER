class_name AdaptiveMusicDirector
extends Node

## Hysteresis-Protected Adaptive Music Stem Director (Stage 7.4).
## Smoothly crossfades STEALTH_INFIL, TENSION_SEARCH, OPEN_COMBAT, and EXFIL_TRIUMPH stems
## driven cleanly by AI alertness, combat escalations, and mission completion signals.

enum MusicState {
	STEALTH_INFIL = 0,
	TENSION_SEARCH = 1,
	OPEN_COMBAT = 2,
	EXFIL_TRIUMPH = 3,
}

const STATE_NAMES := ["STEALTH_INFIL", "TENSION_SEARCH", "OPEN_COMBAT", "EXFIL_TRIUMPH"]
const DEESCALATION_HOLD_S := 4.0

var bus_manager: SpatialAudioBusManager = SpatialAudioBusManager.new()
var audio_bank: ProceduralAudioBank = ProceduralAudioBank.new()
var auto_listen_events: bool = true

var current_state: MusicState = MusicState.STEALTH_INFIL
var state_hold_timer_s: float = 0.0
var stealth_weight: float = 1.0
var tension_weight: float = 0.0
var combat_weight: float = 0.0
var transitions_count: int = 0

var _p_stealth: AudioStreamPlayer = null
var _p_tension: AudioStreamPlayer = null
var _p_combat: AudioStreamPlayer = null


func _ready() -> void:
	bus_manager.ensure_buses()
	audio_bank.build_all()
	_ensure_players()
	if auto_listen_events and EventBus != null:
		if not EventBus.ai_state_changed.is_connected(_on_ai_state_changed):
			EventBus.ai_state_changed.connect(_on_ai_state_changed)
		if not EventBus.mission_state_changed.is_connected(_on_mission_state_changed):
			EventBus.mission_state_changed.connect(_on_mission_state_changed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_cleanup_players()


func _exit_tree() -> void:
	if EventBus != null:
		if EventBus.ai_state_changed.is_connected(_on_ai_state_changed):
			EventBus.ai_state_changed.disconnect(_on_ai_state_changed)
		if EventBus.mission_state_changed.is_connected(_on_mission_state_changed):
			EventBus.mission_state_changed.disconnect(_on_mission_state_changed)
	_cleanup_players()


func _cleanup_players() -> void:
	for p: AudioStreamPlayer in [_p_stealth, _p_tension, _p_combat]:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
			if p.get_parent() == null:
				p.free()
	_p_stealth = null
	_p_tension = null
	_p_combat = null


func _ensure_players() -> void:
	if _p_stealth != null:
		return
	bus_manager.ensure_buses()
	audio_bank.build_all()
	_p_stealth = _make_stem("MusicStealth", "music_stealth_pad")
	_p_tension = _make_stem("MusicTension", "music_tension_pulse")
	_p_combat = _make_stem("MusicCombat", "music_combat_drive")


func _make_stem(n_name: String, clip_id: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = n_name
	p.bus = &"Music"
	p.stream = audio_bank.get_stream(clip_id)
	p.volume_db = -60.0
	if is_inside_tree():
		add_child(p)
	return p


func request_state(new_state: MusicState, immediate: bool = false) -> bool:
	if new_state == current_state:
		if int(new_state) >= int(MusicState.TENSION_SEARCH):
			state_hold_timer_s = DEESCALATION_HOLD_S
		return false
	# Hysteresis: prevent rapid downward stepping before DEESCALATION_HOLD_S expires unless immediate
	if not immediate and int(new_state) < int(current_state) and current_state != MusicState.EXFIL_TRIUMPH:
		if state_hold_timer_s > 0.0:
			return false
	current_state = new_state
	if new_state in [MusicState.TENSION_SEARCH, MusicState.OPEN_COMBAT]:
		state_hold_timer_s = DEESCALATION_HOLD_S
	transitions_count += 1
	if EventBus != null:
		EventBus.music_state_changed.emit(STATE_NAMES[int(new_state)])
	return true


func step_music(delta_s: float) -> void:
	_ensure_players()
	state_hold_timer_s = maxf(state_hold_timer_s - delta_s, 0.0)
	var tgt_s: float = 1.0 if current_state == MusicState.STEALTH_INFIL else 0.0
	var tgt_t: float = 1.0 if current_state in [MusicState.TENSION_SEARCH, MusicState.EXFIL_TRIUMPH] else 0.0
	var tgt_c: float = 1.0 if current_state == MusicState.OPEN_COMBAT else 0.0
	var blend: float = clampf(delta_s * 2.5, 0.0, 1.0)
	stealth_weight = lerpf(stealth_weight, tgt_s, blend)
	tension_weight = lerpf(tension_weight, tgt_t, blend)
	combat_weight = lerpf(combat_weight, tgt_c, blend)
	_p_stealth.volume_db = linear_to_db(maxf(stealth_weight, 0.001))
	_p_tension.volume_db = linear_to_db(maxf(tension_weight, 0.001))
	_p_combat.volume_db = linear_to_db(maxf(combat_weight, 0.001))


func _on_ai_state_changed(_npc_id: String, _prev_state: String, new_state: String, _reason: String) -> void:
	if new_state == "Combat" or new_state == "Suppressed/Pinned":
		request_state(MusicState.OPEN_COMBAT)
	elif new_state in ["Investigating", "Alerted/Searching", "Curious"]:
		if current_state == MusicState.STEALTH_INFIL:
			request_state(MusicState.TENSION_SEARCH)
		elif current_state == MusicState.OPEN_COMBAT:
			request_state(MusicState.TENSION_SEARCH)
	elif new_state == "Unaware":
		request_state(MusicState.STEALTH_INFIL)


func _on_mission_state_changed(_mission_id: String, _prev: String, new_state: String) -> void:
	if new_state == "COMPLETED" or new_state == "EXFIL_READY":
		request_state(MusicState.EXFIL_TRIUMPH, true)
	elif new_state == "ACTIVE" and current_state == MusicState.EXFIL_TRIUMPH:
		request_state(MusicState.STEALTH_INFIL, true)
