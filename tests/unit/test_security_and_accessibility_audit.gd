extends RefCounted

## Unit audit suite verifying crash/corrupt save hardening, stale .tmp cleanup,
## path-traversal/deserialization blocks, ghost tamper detection, and WCAG AA accessibility compliance.


func _cleanup_test_slot(storage: StorageAdapter, slot: String) -> void:
	var root_abs: String = ProjectSettings.globalize_path(storage.base_dir)
	for ext: String in [".tmp", ".dat", ".bak"]:
		var p: String = root_abs.path_join(slot + ext)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var storage := StorageAdapter.new("user://test_audit_saves_10_3")
	storage.ensure_dir()
	var slot := "audit_slot"
	_cleanup_test_slot(storage, slot)

	# Test 1: Atomic save -> stale .tmp injected -> load_slot cleans stale .tmp and returns clean data
	var s1: Dictionary = storage.save_slot(slot, {"xp": 100, "rank": 2})
	var s2: Dictionary = storage.save_slot(slot, {"xp": 250, "rank": 3})
	var root_abs: String = ProjectSettings.globalize_path(storage.base_dir)
	var tmp_file := FileAccess.open(root_abs.path_join(slot + ".tmp"), FileAccess.WRITE)
	if tmp_file != null:
		tmp_file.store_string("{stale_interrupted_write")
		tmp_file.close()
	var l1: Dictionary = storage.load_slot(slot)
	if (
		bool(s1.get("ok", false))
		and bool(s2.get("ok", false))
		and bool(l1.get("ok", false))
		and bool(l1.get("stale_tmp_cleaned", false))
		and not FileAccess.file_exists(root_abs.path_join(slot + ".tmp"))
		and int((l1.get("data", {}) as Dictionary).get("xp", 0)) == 250
	):
		passed += 1
	else:
		failed += 1
		errors.append("Stale .tmp cleanup / save load verification failed: " + str(l1))

	# Test 2: Corrupt primary .dat -> recovers from .bak AND heals primary .dat cleanly
	var dat_file := FileAccess.open(root_abs.path_join(slot + ".dat"), FileAccess.WRITE)
	if dat_file != null:
		dat_file.store_string("{\"header\":\"ZL_SAVE_V1\",\"sha256\":\"bad\",\"payload\":\"{}\"}")
		dat_file.close()
	var l_rec: Dictionary = storage.load_slot(slot)
	var l_healed: Dictionary = storage.load_slot(slot)
	if (
		bool(l_rec.get("ok", false))
		and bool(l_rec.get("recovered_from_backup", false))
		and int((l_rec.get("data", {}) as Dictionary).get("xp", 0)) == 100
		and bool(l_healed.get("ok", false))
		and not bool(l_healed.get("recovered_from_backup", true))
	):
		passed += 1
	else:
		failed += 1
		errors.append("Primary .dat recovery & self-healing failed: rec=%s healed=%s" % [str(l_rec), str(l_healed)])

	# Test 3: Path traversal / invalid slot names and oversized save payload rejected cleanly
	var bad_slot: Dictionary = storage.save_slot("../escape", {"a": 1})
	var load_bad: Dictionary = storage.load_slot("../escape")
	var giant := {"blob": "X".repeat(StorageAdapter.MAX_SAVE_BYTES + 1024)}
	var over_res: Dictionary = storage.save_slot(slot, giant)
	if not bool(bad_slot.get("ok", true)) and not bool(load_bad.get("ok", true)) and not bool(over_res.get("ok", true)):
		passed += 1
	else:
		failed += 1
		errors.append("Security boundary failed on slot traversal or oversized save payload.")

	_cleanup_test_slot(storage, slot)

	# Test 4: ModScenarioValidator security fuzzing rejects traversal, script tokens, and oversized inputs
	var fuzz_traversal := '{"schema_version":1,"scene_path":"res://scenes/../evil.tscn"}'
	var fuzz_script := '{"schema_version":1,"scene_path":"res://scenes/boreal_outpost.tscn","note":"OS.execute"}'
	var fuzz_big := '{"a":"' + "Z".repeat(ModScenarioValidator.MAX_PAYLOAD_BYTES + 32) + '"}'
	if (
		not bool(ModScenarioValidator.validate_json_text(fuzz_traversal).get("ok", true))
		and not bool(ModScenarioValidator.validate_json_text(fuzz_script).get("ok", true))
		and not bool(ModScenarioValidator.validate_json_text(fuzz_big).get("ok", true))
	):
		passed += 1
	else:
		failed += 1
		errors.append("ModScenarioValidator failed to block security fuzz payloads.")

	# Test 5: AsyncGhostChallengeSync rejects forged digest and tampered scores
	var ghost := AsyncGhostChallengeSync.new()
	var pkt: String = ghost.export_ghost_packet("Audit-01", {"drill_id": "drill_cold_bore_300m", "medal": "GOLD", "score": 950.0, "spread_moa": 0.75, "elapsed_s": 5.5, "hits": 1}, [])
	var tampered_pkt: String = pkt.replace("950", "9999")
	var imp_bad: Dictionary = ghost.verify_and_import_packet(tampered_pkt)
	if not bool(imp_bad.get("ok", true)):
		passed += 1
	else:
		failed += 1
		errors.append("AsyncGhostChallengeSync failed to reject tampered score packet.")

	# Test 6: All 5 Accessibility palettes meet WCAG AA contrast floors + touch/font minimums
	var tokens := UiDesignTokens.new()
	tokens.load_tokens()
	var wcag_ok: bool = tokens.palettes.size() >= 5
	for pid: String in AccessibilityProfile.PALETTE_ORDER:
		var bg_p: Color = tokens.get_palette_color("bg_panel", pid)
		var bg_b: Color = tokens.get_palette_color("bg_button_normal", pid)
		var c_txt: float = tokens.compute_contrast_ratio(tokens.get_palette_color("text_primary", pid), bg_p)
		var c_mut: float = tokens.compute_contrast_ratio(tokens.get_palette_color("text_muted", pid), bg_p)
		var c_foc: float = tokens.compute_contrast_ratio(tokens.get_palette_color("border_focus", pid), bg_b)
		var c_dng: float = tokens.compute_contrast_ratio(tokens.get_palette_color("accent_danger", pid), bg_p)
		if c_txt < 7.0 or c_mut < 4.5 or c_foc < 4.5 or c_dng < 4.5:
			wcag_ok = false
			errors.append("WCAG contrast floor failed for palette '%s' (txt=%.2f mut=%.2f foc=%.2f dng=%.2f)" % [pid, c_txt, c_mut, c_foc, c_dng])
	if wcag_ok and tokens.get_min_touch_target_px(true) >= 48 and tokens.get_font_size("caption", false) >= 12:
		passed += 1
	else:
		failed += 1
		if errors.is_empty():
			errors.append("Accessibility touch/font minimum audit failed.")

	# Test 7: AccessibilityProfile preserves pure 1.0x Simulation default & applies motor toggle overrides
	var prof := AccessibilityProfile.new()
	prof.reset_defaults()
	var sim_pure: bool = (prof.assist_preset == AccessibilityProfile.AssistPreset.SIMULATION and is_equal_approx(prof.sway_reduction_factor, 1.0) and is_equal_approx(prof.breath_duration_scale, 1.0))
	prof.set_assist_preset(AccessibilityProfile.AssistPreset.TACTICAL_ASSIST)
	var assist_changed: bool = (prof.sway_reduction_factor < 1.0 and prof.breath_duration_scale > 1.0)
	if sim_pure and assist_changed:
		passed += 1
	else:
		failed += 1
		errors.append("AccessibilityProfile assist/simulation purity check failed.")

	return {"passed": passed, "failed": failed, "errors": errors}
