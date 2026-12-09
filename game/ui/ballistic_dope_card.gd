class_name BallisticDopeCard
extends PanelContainer

## Live RK4 Ballistic DOPE Card & Holdover Table (Stage 8.2, RISK-007).
## Recomputes drop (cm / MIL), crosswind hold (MIL / MOA), velocity, flight time,
## and transonic boundary warnings strictly on weapon/ammo/zero/wind changes (never per-frame).

const DOPE_RANGES_M := [100.0, 200.0, 300.0, 400.0, 500.0, 600.0, 700.0, 800.0, 900.0, 1000.0]
const SPEED_OF_SOUND_MPS := 343.0

var rows: Array[Dictionary] = []
var compact_mode: bool = false
var last_zero_m: float = 300.0
var last_wind_cross_mps: float = 0.0
var last_ammo_id: String = ""
var kestrel_telemetry: Dictionary = {}
var kestrel_active: bool = false

var _vbox: VBoxContainer
var _header_label: Label
var _table_label: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()


func _build_ui() -> void:
	if _vbox != null:
		return
	_vbox = VBoxContainer.new()
	_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vbox)

	_header_label = Label.new()
	_header_label.text = "BALLISTIC DOPE CARD (K)"
	_header_label.add_theme_font_size_override("font_size", 14)
	_vbox.add_child(_header_label)

	_table_label = Label.new()
	_table_label.text = "No chambered ballistic data"
	_table_label.add_theme_font_size_override("font_size", 12)
	_vbox.add_child(_table_label)


func set_compact_mode(is_compact: bool) -> void:
	compact_mode = is_compact
	_refresh_text()


func set_kestrel_telemetry(reading: Dictionary, is_active: bool) -> void:
	kestrel_telemetry = reading.duplicate(true)
	kestrel_active = is_active
	_refresh_text()


func recompute_table(
	solver: BallisticsSolver,
	ammo: AmmoSpec,
	zero_distance_m: float,
	crosswind_mps: float = 0.0
) -> Array[Dictionary]:
	rows.clear()
	last_zero_m = maxf(zero_distance_m, 50.0)
	last_wind_cross_mps = crosswind_mps
	last_ammo_id = ammo.id if ammo != null else "standard"
	if solver == null or ammo == null:
		_refresh_text()
		return rows

	var pitch_rad: float = solver.solve_zero_pitch_rad(last_zero_m, ammo, 0.005)
	var dir := Vector3(0.0, sin(pitch_rad), -cos(pitch_rad))
	var wind_vec := Vector3(crosswind_mps, 0.0, 0.0)

	for dist_m: float in DOPE_RANGES_M:
		var sim: Dictionary = solver.simulate_to_distance(Vector3.ZERO, dir, dist_m, ammo, wind_vec, 0.005)
		if not bool(sim.get("reached", false)):
			break
		var drop_m: float = float(sim.get("drop_m", 0.0))
		var drift_m: float = float(sim.get("drift_m", 0.0))
		var vel_mps: float = float(sim.get("speed_mps", 0.0))
		var time_s: float = float(sim.get("time_s", 0.0))
		# Positive hold MIL means dial UP / aim UP to counter gravity drop
		var drop_mil: float = (-drop_m / dist_m) * 1000.0
		# Wind pushes bullet toward +X -> hold opposite direction (-drift_m)
		var wind_mil: float = (-drift_m / dist_m) * 1000.0
		rows.append({
			"distance_m": dist_m,
			"drop_cm": drop_m * 100.0,
			"drop_mil": drop_mil,
			"wind_mil": wind_mil,
			"wind_moa": wind_mil * 3.43775,
			"velocity_mps": vel_mps,
			"time_s": time_s,
			"transonic": vel_mps <= SPEED_OF_SOUND_MPS,
		})

	_refresh_text()
	return rows


func _refresh_text() -> void:
	_build_ui()
	_header_label.text = "DOPE [%s] | ZERO %.0fm | X-WIND %.1f m/s" % [
		last_ammo_id.to_upper(),
		last_zero_m,
		last_wind_cross_mps,
	]
	if kestrel_active and not kestrel_telemetry.is_empty():
		_header_label.text += "\nKESTREL 5700: %d O'CLK %.1f m/s | DA %.0fm | RHO %.3f kg/m3 | %.0fC %.0f%%RH" % [
			int(kestrel_telemetry.get("wind_clock", 12)),
			float(kestrel_telemetry.get("wind_speed_mps", 0.0)),
			float(kestrel_telemetry.get("density_altitude_m", 350.0)),
			float(kestrel_telemetry.get("air_density_kg_m3", 1.225)),
			float(kestrel_telemetry.get("temperature_c", 15.0)),
			float(kestrel_telemetry.get("humidity_pct", 45.0)),
		]
	if rows.is_empty():
		_table_label.text = "Awaiting BallisticsSolver..."
		return

	var lines: PackedStringArray = []
	lines.append("RNG   | DROP(cm/MIL)   | WIND(MIL) | VEL(m/s) | TOF")
	var stride: int = 2 if compact_mode else 1
	for i: int in range(0, rows.size(), stride):
		var r: Dictionary = rows[i]
		var tr_flag: String = "!" if bool(r["transonic"]) else " "
		lines.append("%4.0fm | %+6.1f / %+5.2f | %+6.2f    | %4.0f%s    | %.2fs" % [
			float(r["distance_m"]),
			float(r["drop_cm"]),
			float(r["drop_mil"]),
			float(r["wind_mil"]),
			float(r["velocity_mps"]),
			tr_flag,
			float(r["time_s"]),
		])
	_table_label.text = "\n".join(lines)
