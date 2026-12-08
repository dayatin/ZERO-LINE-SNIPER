extends RefCounted

## Unit test verifying Subphase 11.1 machine-readable SUBPHASE_TRACKER.json schema
## and captured before-state visual baseline manifest integrity.

const ALLOWED_STATUSES := [
	"NOT_STARTED",
	"PLANNED",
	"APPROVED",
	"IN_PROGRESS",
	"BLOCKED",
	"FAILED",
	"NEEDS_REVIEW",
	"COMPLETED",
]


func _resolve_repo_root() -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--tests-root="):
			return a.substr("--tests-root=".length()).simplify_path()
	return ProjectSettings.globalize_path("res://").path_join("..").simplify_path()


func run_tests() -> Dictionary:
	var passed: int = 0
	var failed: int = 0
	var errors: Array[String] = []
	var root: String = _resolve_repo_root()

	# Test 1: SUBPHASE_TRACKER.json parses cleanly and uses strict 8-value status enum
	var tracker_path: String = root.path_join("SUBPHASE_TRACKER.json")
	if not FileAccess.file_exists(tracker_path):
		failed += 1
		errors.append("Missing SUBPHASE_TRACKER.json at " + tracker_path)
	else:
		var p := JSON.new()
		if p.parse(FileAccess.get_file_as_string(tracker_path)) != OK or typeof(p.data) != TYPE_DICTIONARY:
			failed += 1
			errors.append("Invalid JSON in SUBPHASE_TRACKER.json")
		else:
			var d := p.data as Dictionary
			var subs: Array = d.get("subphases", []) as Array
			var ok_enum: bool = subs.size() >= 18
			for s: Variant in subs:
				if not (s is Dictionary):
					ok_enum = false
					break
				var st: String = str((s as Dictionary).get("status", ""))
				if not (st in ALLOWED_STATUSES):
					ok_enum = false
					errors.append("Disallowed status '%s' in SUBPHASE_TRACKER.json" % st)
			if ok_enum and int(d.get("schema_version", 0)) == 1:
				passed += 1
			else:
				failed += 1
				if errors.is_empty():
					errors.append("SUBPHASE_TRACKER.json schema_version or subphase count check failed.")

	# Test 2: Visual baseline metrics manifest exists with Forward+ & Forward Mobile captures
	var metrics_path: String = root.path_join("tests/visual_baseline/before_v1_0_0/baseline_metrics.json")
	if not FileAccess.file_exists(metrics_path):
		failed += 1
		errors.append("Missing baseline_metrics.json at " + metrics_path)
	else:
		var mp := JSON.new()
		if mp.parse(FileAccess.get_file_as_string(metrics_path)) == OK and typeof(mp.data) == TYPE_DICTIONARY:
			var caps: Dictionary = (mp.data as Dictionary).get("captures", {}) as Dictionary
			if (
				caps.has("proving_ground_forward_plus")
				and caps.has("boreal_outpost_forward_plus")
				and caps.has("proving_ground_mobile")
				and caps.has("boreal_outpost_mobile")
			):
				passed += 1
			else:
				failed += 1
				errors.append("baseline_metrics.json missing required 4 scene/renderer captures: " + str(caps.keys()))
		else:
			failed += 1
			errors.append("Malformed baseline_metrics.json")

	return {"passed": passed, "failed": failed, "errors": errors}
