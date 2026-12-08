extends RefCounted

## Unit tests verifying five-platform OS adapter contracts, capabilities,
## project.godot mobile/desktop rendering invariants, and all 5 export presets.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	var os_cases := [
		{"os": "Windows", "id": "windows", "ff": "desktop", "touch": false, "gyro": false, "mouse": true, "sa": false, "rend": "forward_plus", "api": "vulkan_d3d12"},
		{"os": "Linux", "id": "linux", "ff": "desktop", "touch": false, "gyro": false, "mouse": true, "sa": false, "rend": "forward_plus", "api": "vulkan"},
		{"os": "macOS", "id": "macos", "ff": "desktop", "touch": false, "gyro": false, "mouse": true, "sa": false, "rend": "forward_plus", "api": "metal_moltenvk"},
		{"os": "Android", "id": "android", "ff": "mobile", "touch": true, "gyro": true, "mouse": false, "sa": true, "rend": "mobile", "api": "vulkan_mobile"},
		{"os": "iOS", "id": "ios", "ff": "mobile", "touch": true, "gyro": true, "mouse": false, "sa": true, "rend": "mobile", "api": "metal_mobile"},
	]

	for c: Dictionary in os_cases:
		var adapter: PlatformAdapterBase = PlatformFactory.create_for_os(c["os"])
		var prof: Dictionary = adapter.validate_profile()
		var caps: Dictionary = adapter.get_capabilities()
		if (
			bool(prof.get("ok", false))
			and String(caps.get("platform_id", "")) == c["id"]
			and String(caps.get("form_factor", "")) == c["ff"]
			and bool(caps.get("supports_touch", false)) == c["touch"]
			and bool(caps.get("supports_gyro", false)) == c["gyro"]
			and bool(caps.get("supports_mouse_capture", false)) == c["mouse"]
			and bool(caps.get("requires_safe_area", false)) == c["sa"]
			and String(caps.get("default_renderer", "")) == c["rend"]
			and String(caps.get("graphics_api", "")) == c["api"]
			and String(caps.get("preferred_orientation", "")) == "landscape"
		):
			passed += 1
		else:
			failed += 1
			errors.append("Platform adapter mismatch for OS %s: caps=%s prof=%s" % [c["os"], str(caps), str(prof)])

	# Test 6: ProjectSettings cross-platform rendering & mobile orientation settings (works in editor & standalone .pck)
	var etc2_ok: bool = bool(ProjectSettings.get_setting("rendering/textures/vram_compression/import_etc2_astc", false))
	var s3tc_ok: bool = bool(ProjectSettings.get_setting("rendering/textures/vram_compression/import_s3tc_bptc", false))
	var mob_rend: String = String(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile", ""))
	var orient: int = int(ProjectSettings.get_setting("display/window/handheld/orientation", -1))
	if etc2_ok and s3tc_ok and mob_rend == "mobile" and orient == 0:
		passed += 1
	else:
		failed += 1
		errors.append("ProjectSettings missing required cross-platform mobile/VRAM settings (etc2=%s s3tc=%s mob=%s orient=%d)." % [str(etc2_ok), str(s3tc_ok), mob_rend, orient])

	# Test 7: export_presets.cfg contains all 5 target presets and ARM64/universal targets
	var presets_path: String = "res://export_presets.cfg"
	if not FileAccess.file_exists(presets_path):
		var tests_root: String = ""
		for a: String in OS.get_cmdline_user_args():
			if a.begins_with("--tests-root="):
				tests_root = a.substr("--tests-root=".length())
		if not tests_root.is_empty():
			presets_path = tests_root.path_join("game/export_presets.cfg")
		else:
			presets_path = ProjectSettings.globalize_path("res://").path_join("export_presets.cfg")
	var presets_cfg: String = FileAccess.get_file_as_string(presets_path)
	if (
		presets_cfg.contains("name=\"Windows Desktop\"")
		and presets_cfg.contains("name=\"Linux\"")
		and presets_cfg.contains("name=\"macOS\"")
		and presets_cfg.contains("name=\"Android\"")
		and presets_cfg.contains("name=\"iOS\"")
		and presets_cfg.contains("binary_format/architecture=\"universal\"")
		and presets_cfg.contains("architectures/arm64-v8a=true")
		and presets_cfg.contains("architectures/arm64=true")
	):
		passed += 1
	else:
		failed += 1
		errors.append("export_presets.cfg missing required five-platform preset configurations at: " + presets_path)

	return {"passed": passed, "failed": failed, "errors": errors}
