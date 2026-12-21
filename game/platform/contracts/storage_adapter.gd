class_name StorageAdapter
extends RefCounted

## Crash-safe atomic save/load adapter with SHA-256 integrity envelope and
## automatic .bak fallback recovery (ADR-007, REQ-XPL-004).

const MAGIC_HEADER := "ZL_SAVE_V1"
const MAX_SAVE_BYTES := 524288 # 512 KB hard cap against corrupted/oversized envelopes

var base_dir: String = "user://saves"


func _init(save_root: String = "user://saves") -> void:
	base_dir = save_root


func ensure_dir() -> Error:
	return DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(base_dir))


func _slot_paths(slot_name: String) -> Dictionary:
	var safe_slot: String = slot_name.replace("..", "").replace("/", "_").replace("\\", "_").validate_filename()
	if safe_slot.is_empty():
		safe_slot = "default_slot"
	var root_abs: String = ProjectSettings.globalize_path(base_dir)
	return {
		"tmp": root_abs.path_join(safe_slot + ".tmp"),
		"dat": root_abs.path_join(safe_slot + ".dat"),
		"bak": root_abs.path_join(safe_slot + ".bak"),
	}


func _compute_sha256_hex(payload_json: String) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(payload_json.to_utf8_buffer())
	return ctx.finish().hex_encode()


func cleanup_stale_tmp(slot_name: String) -> bool:
	var paths: Dictionary = _slot_paths(slot_name)
	if FileAccess.file_exists(paths["tmp"]):
		DirAccess.remove_absolute(paths["tmp"])
		return true
	return false


func save_slot(slot_name: String, data: Dictionary) -> Dictionary:
	if slot_name.is_empty() or slot_name.length() > 64 or ".." in slot_name:
		return {"ok": false, "error": "Invalid save slot identifier"}
	var dir_err: Error = ensure_dir()
	if dir_err != OK:
		return {"ok": false, "error": "Failed to create save directory (%d)" % dir_err}

	cleanup_stale_tmp(slot_name)
	var paths: Dictionary = _slot_paths(slot_name)
	var payload_json: String = JSON.stringify(data)
	var envelope := {
		"header": MAGIC_HEADER,
		"sha256": _compute_sha256_hex(payload_json),
		"payload": payload_json,
	}
	var raw_text: String = JSON.stringify(envelope)
	if raw_text.length() > MAX_SAVE_BYTES:
		return {"ok": false, "error": "Save payload exceeds %d byte cap" % MAX_SAVE_BYTES}

	# 1. Write to temporary staging file and flush to disk
	var tmp_file := FileAccess.open(paths["tmp"], FileAccess.WRITE)
	if tmp_file == null:
		return {"ok": false, "error": "Failed to open tmp save: %s" % paths["tmp"]}
	tmp_file.store_string(raw_text)
	tmp_file.flush()
	tmp_file.close()

	# 2. Rotate existing valid .dat to .bak before replacing .dat
	if FileAccess.file_exists(paths["dat"]):
		var copy_err: Error = DirAccess.copy_absolute(paths["dat"], paths["bak"])
		if copy_err != OK:
			return {"ok": false, "error": "Failed rotating backup save (%d)" % copy_err}

	# 3. Atomic rename tmp -> dat
	var rename_err: Error = DirAccess.rename_absolute(paths["tmp"], paths["dat"])
	if rename_err != OK:
		return {"ok": false, "error": "Failed atomic rename (%d)" % rename_err}

	return {"ok": true, "path": paths["dat"], "sha256": envelope["sha256"]}


func _try_read_verified(file_path: String) -> Dictionary:
	if not FileAccess.file_exists(file_path):
		return {"ok": false, "reason": "missing"}
	var f := FileAccess.open(file_path, FileAccess.READ)
	if f == null:
		return {"ok": false, "reason": "unreadable"}
	if f.get_length() > MAX_SAVE_BYTES:
		f.close()
		return {"ok": false, "reason": "oversized_envelope"}
	var text: String = f.get_as_text()
	f.close()

	var parser := JSON.new()
	if parser.parse(text) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return {"ok": false, "reason": "invalid_envelope_json"}
	var env: Dictionary = parser.data
	if env.get("header", "") != MAGIC_HEADER:
		return {"ok": false, "reason": "invalid_header"}
	var payload_str: String = env.get("payload", "")
	var expected_hash: String = env.get("sha256", "")
	if _compute_sha256_hex(payload_str) != expected_hash:
		return {"ok": false, "reason": "sha256_mismatch"}
	var payload_parser := JSON.new()
	if payload_parser.parse(payload_str) != OK or typeof(payload_parser.data) != TYPE_DICTIONARY:
		return {"ok": false, "reason": "invalid_payload_json"}
	return {"ok": true, "data": payload_parser.data}


func load_slot(slot_name: String) -> Dictionary:
	if slot_name.is_empty() or slot_name.length() > 64 or ".." in slot_name:
		return {"ok": false, "recovered_from_backup": false, "error": "invalid_slot_name"}
	var stale_tmp_cleaned: bool = cleanup_stale_tmp(slot_name)
	var paths: Dictionary = _slot_paths(slot_name)
	var primary: Dictionary = _try_read_verified(paths["dat"])
	if primary["ok"]:
		return {"ok": true, "data": primary["data"], "recovered_from_backup": false, "stale_tmp_cleaned": stale_tmp_cleaned}

	# Primary missing or corrupt -> attempt transparent .bak recovery and heal .dat cleanly
	var backup: Dictionary = _try_read_verified(paths["bak"])
	if backup["ok"]:
		save_slot(slot_name, backup["data"])
		return {
			"ok": true,
			"data": backup["data"],
			"recovered_from_backup": true,
			"stale_tmp_cleaned": stale_tmp_cleaned,
			"primary_error": primary["reason"],
		}

	return {
		"ok": false,
		"recovered_from_backup": false,
		"stale_tmp_cleaned": stale_tmp_cleaned,
		"error": "Primary (%s) and backup (%s) unavailable" % [primary["reason"], backup["reason"]],
	}
