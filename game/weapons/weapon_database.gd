class_name WeaponDatabase
extends RefCounted

## Loads and validates versioned JSON weapon & ammunition definitions from res://data/.

const AMMO_DIR := "res://data/ammunition"
const WEAPON_DIR := "res://data/weapons"
const OPTIC_DIR := "res://data/optics"

var ammos: Dictionary = {}
var weapons: Dictionary = {}
var optics: Dictionary = {}


func load_all() -> Dictionary:
	ammos.clear()
	weapons.clear()
	optics.clear()
	var errors: Array[String] = []

	for path: String in _list_json_files(OPTIC_DIR):
		var parsed: Dictionary = _read_json_dict(path)
		if parsed.is_empty():
			errors.append("Invalid optic JSON: " + path)
			continue
		var o := OpticSpec.from_dict(parsed)
		if o.id.is_empty() or o.min_magnification <= 0.0:
			errors.append("Invalid OpticSpec fields in: " + path)
			continue
		optics[o.id] = o

	for path: String in _list_json_files(AMMO_DIR):
		var parsed: Dictionary = _read_json_dict(path)
		if parsed.is_empty():
			errors.append("Invalid ammo JSON: " + path)
			continue
		var a := AmmoSpec.from_dict(parsed)
		if a.id.is_empty() or a.muzzle_velocity_mps <= 0.0:
			errors.append("Invalid AmmoSpec fields in: " + path)
			continue
		ammos[a.id] = a

	for path: String in _list_json_files(WEAPON_DIR):
		var parsed: Dictionary = _read_json_dict(path)
		if parsed.is_empty():
			errors.append("Invalid weapon JSON: " + path)
			continue
		var w := WeaponSpec.from_dict(parsed)
		if w.id.is_empty() or w.magazine_capacity <= 0 or w.default_ammo_id.is_empty():
			errors.append("Invalid WeaponSpec fields in: " + path)
			continue
		if not ammos.has(w.default_ammo_id):
			errors.append("Weapon %s references missing default_ammo_id '%s'" % [w.id, w.default_ammo_id])
			continue
		weapons[w.id] = w

	return {"ok": errors.is_empty(), "weapons": weapons.size(), "ammos": ammos.size(), "optics": optics.size(), "errors": errors}


func get_weapon(weapon_id: String) -> WeaponSpec:
	return weapons.get(weapon_id, null) as WeaponSpec


func get_ammo(ammo_id: String) -> AmmoSpec:
	return ammos.get(ammo_id, null) as AmmoSpec


func get_optic(optic_id: String) -> OpticSpec:
	return optics.get(optic_id, null) as OpticSpec


func _list_json_files(dir_path: String) -> Array[String]:
	var files: Array[String] = []
	var da := DirAccess.open(dir_path)
	if da == null:
		return files
	da.list_dir_begin()
	var fname: String = da.get_next()
	while not fname.is_empty():
		if not da.current_is_dir() and fname.ends_with(".json"):
			files.append(dir_path.path_join(fname))
		fname = da.get_next()
	da.list_dir_end()
	files.sort()
	return files


func _read_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text: String = FileAccess.get_file_as_string(path)
	var parser := JSON.new()
	if parser.parse(text) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return {}
	return parser.data as Dictionary
