extends RefCounted

## Unit tests for Stage 9.1: OpenWorldSectorSpec manifest validation, spatial bounds,
## OpenWorldDirector boundary crossings, ContractGenerator dispatch & combat-locked FOB actions.


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []

	# 1. Sector manifest parsing & XZ spatial bounds
	var manifest: Dictionary = OpenWorldSectorSpec.load_manifest()
	var s_boreal := manifest.get("sector_boreal_outpost", null) as OpenWorldSectorSpec
	var s_alpine := manifest.get("sector_alpine_ridge", null) as OpenWorldSectorSpec
	var s_arid := manifest.get("sector_arid_overlook", null) as OpenWorldSectorSpec
	var spec_ok: bool = (
		manifest.size() == 3
		and s_boreal != null and s_boreal.contains_xz(Vector3(0.0, 0.0, -45.0))
		and s_alpine != null and s_alpine.contains_xz(Vector3(0.0, 0.0, -325.0))
		and s_arid != null and s_arid.contains_xz(Vector3(280.0, 0.0, -45.0))
		and not s_boreal.contains_xz(Vector3(280.0, 0.0, -45.0))
	)
	if spec_ok:
		passed += 1
	else:
		failed += 1
		errors.append("OpenWorldSectorSpec manifest parse or XZ spatial bounds check failed")

	# 2. Sector transition, discovery, contract generation & combat alert lock
	var dir := OpenWorldDirector.new()
	dir.auto_listen_events = false
	var count: int = dir.load_world_sectors()
	var step_res: Dictionary = dir.step_director(Vector3(0.0, 0.0, -325.0))
	var contract: MissionSpec = dir.generate_sector_contract("sector_alpine_ridge")

	dir._on_ai_state_changed("g1", "Unaware", "Combat", "shot")
	var blocked_ft: Dictionary = dir.fast_travel_to_fob("sector_boreal_outpost", null)
	var blocked_rs: Dictionary = dir.resupply_at_fob(null)
	dir._on_ai_state_changed("g1", "Combat", "Unaware", "clear")
	var open_ft: Dictionary = dir.fast_travel_to_fob("sector_arid_overlook", null)
	dir.free()

	if (
		count == 3
		and bool(step_res.get("changed", false))
		and str(step_res.get("active_sector", "")) == "sector_alpine_ridge"
		and contract != null
		and contract.validate().is_empty()
		and not bool(blocked_ft.get("ok", true))
		and not bool(blocked_rs.get("ok", true))
		and bool(open_ft.get("ok", false))
	):
		passed += 1
	else:
		failed += 1
		errors.append("OpenWorldDirector boundary crossing, contract gen, or combat FOB lock failed")

	return {"passed": passed, "failed": failed, "errors": errors}
