extends Node

## Central typed signal bus decoupling Zero Line core systems and platform adapters.

signal quality_tier_changed(new_tier: int, tier_name: String, render_scale: float)
signal lifecycle_state_changed(state_name: String)
signal memory_pressure_warning(level: int)
signal save_completed(slot_name: String, recovered_from_backup: bool)
signal save_failed(slot_name: String, reason: String)
signal shader_warmup_completed(compiled_count: int, duration_ms: float)
signal telemetry_updated(snapshot: Dictionary)
signal input_device_changed(device_name: String, glyph_family: String)
signal input_profile_saved(ok: bool)
signal player_stance_changed(stance_id: int, stance_name: String)
signal player_vitals_updated(stamina: float, heart_rate_bpm: float, noise_radius_m: float)
signal traversal_state_changed(state_name: String)
signal interaction_prompt_changed(visible: bool, prompt_text: String)
signal world_interaction_triggered(target_name: String, new_state: bool)
signal weapon_fired(weapon_id: String, ammo_id: String, shot_count: int)
signal weapon_state_changed(state_name: String)
signal ammo_changed(weapon_id: String, chambered: bool, mag_rounds: int, reserve_rounds: int, ammo_id: String)
signal weapon_braced_changed(is_braced: bool)
signal optic_state_changed(magnification: float, zero_distance_m: float, windage_clicks: int, illuminated: bool)
