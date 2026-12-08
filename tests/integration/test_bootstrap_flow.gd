extends RefCounted

## Integration tests verifying atomic SHA-256 StorageAdapter crash/corruption
## recovery and ServiceRegistry + ShaderPrewarmer integration.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. Atomic save + .bak rotation + SHA-256 corruption recovery
	var temp_dir: String = OS.get_temp_dir().path_join("zeroline_save_test_%d" % Time.get_ticks_usec())
	var store := StorageAdapter.new(temp_dir)

	var save1: Dictionary = store.save_slot("campaign_slot1", {"mission": 1, "score": 450})
	var save2: Dictionary = store.save_slot("campaign_slot1", {"mission": 2, "score": 980})
	var load_ok: Dictionary = store.load_slot("campaign_slot1")

	if save1.get("ok", false) and save2.get("ok", false) and load_ok.get("ok", false) and not load_ok.get("recovered_from_backup", true) and load_ok["data"]["mission"] == 2:
		passed += 1
	else:
		failed += 1
		errors.append("Primary save/load failed: %s" % str(load_ok))

	# Corrupt primary .dat file intentionally -> verify transparent fallback to .bak (mission 1)
	var dat_path: String = temp_dir.path_join("campaign_slot1.dat")
	var corrupt_file := FileAccess.open(dat_path, FileAccess.WRITE)
	if corrupt_file:
		corrupt_file.store_string("{CORRUPTED_BYTES_SIMULATING_POWER_LOSS")
		corrupt_file.close()

	var recovered: Dictionary = store.load_slot("campaign_slot1")
	if recovered.get("ok", false) and recovered.get("recovered_from_backup", false) and recovered["data"]["mission"] == 1:
		passed += 1
	else:
		failed += 1
		errors.append("Backup .bak corruption recovery failed: %s" % str(recovered))

	# Clean up temp save files
	for ext: String in [".dat", ".bak", ".tmp"]:
		var p: String = temp_dir.path_join("campaign_slot1" + ext)
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	DirAccess.remove_absolute(temp_dir)

	# 2. ServiceRegistry + PlatformAdapter + ShaderPrewarmer integration
	var win_adapter: PlatformAdapterBase = PlatformFactory.create_for_os("Windows")
	ServiceRegistry.register_service(&"test_platform", win_adapter)
	var resolved: Object = ServiceRegistry.get_service(&"test_platform")
	var prewarmer := ShaderPrewarmer.new()
	var mat := StandardMaterial3D.new()
	var warm: Dictionary = prewarmer.warmup_materials(null, [mat])
	ServiceRegistry.unregister_service(&"test_platform")

	if resolved == win_adapter and not ServiceRegistry.has_service(&"test_platform") and warm.get("compiled", 0) == 1:
		passed += 1
	else:
		failed += 1
		errors.append("ServiceRegistry / ShaderPrewarmer integration failed")

	return {"passed": passed, "failed": failed, "errors": errors}
