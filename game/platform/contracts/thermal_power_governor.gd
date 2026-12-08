class_name ThermalAndPowerGovernor
extends RefCounted

## Mobile Battery, Thermal Throttling & Memory Pressure Governor (Stage 10.1, REQ-PRF-002).
## Queries OS power telemetry / thermal limits to cap FPS smoothly, impose quality ceilings
## on QualityAdapter without oscillation, and emit memory_pressure_warning for pool trimming.

enum ThermalState {
	NOMINAL = 0,
	MODERATE = 1,
	SERIOUS = 2,
	CRITICAL = 3,
}

const STATE_NAMES := ["NOMINAL", "MODERATE", "SERIOUS", "CRITICAL"]

var thermal_state: ThermalState = ThermalState.NOMINAL
var battery_percent: int = 100
var on_battery: bool = false
var target_fps_cap: int = 0 # 0 = uncapped
var allow_engine_fps_cap: bool = true
var ram_budget_mb: float = 2500.0
var trim_events_emitted: int = 0


func evaluate_power_and_thermals(
	quality: QualityAdapter,
	is_mobile: bool,
	viewport: Viewport = null,
	override_battery_pct: int = -1,
	override_thermal: int = -1,
	override_ram_mb: float = -1.0
) -> Dictionary:
	ram_budget_mb = 1800.0 if is_mobile else 3500.0
	if override_battery_pct >= 0:
		battery_percent = clampi(override_battery_pct, 0, 100)
		on_battery = true
	else:
		on_battery = is_mobile
		battery_percent = 100

	if override_thermal >= 0:
		thermal_state = clampi(override_thermal, 0, 3) as ThermalState
	elif quality != null and quality.current_tier == QualityAdapter.Tier.MOBILE_BATTERY:
		thermal_state = ThermalState.MODERATE
	else:
		thermal_state = ThermalState.NOMINAL

	# Determine thermal/battery FPS cap & visual tier ceiling (higher enum idx = lower fidelity)
	var min_quality_idx: int = int(QualityAdapter.Tier.MEDIUM) if is_mobile else int(QualityAdapter.Tier.ULTRA)
	target_fps_cap = 60 if is_mobile else 0

	if thermal_state == ThermalState.CRITICAL or (on_battery and battery_percent < 18):
		min_quality_idx = int(QualityAdapter.Tier.MOBILE_BATTERY)
		target_fps_cap = 30
	elif thermal_state == ThermalState.SERIOUS or (on_battery and battery_percent < 32):
		min_quality_idx = maxi(min_quality_idx, int(QualityAdapter.Tier.LOW))
		target_fps_cap = 45 if is_mobile else 60
	elif thermal_state == ThermalState.MODERATE:
		min_quality_idx = maxi(min_quality_idx, int(QualityAdapter.Tier.LOW if is_mobile else QualityAdapter.Tier.MEDIUM))
		target_fps_cap = 45 if is_mobile else 60

	if allow_engine_fps_cap and DisplayServer.get_name() != "headless":
		Engine.max_fps = target_fps_cap

	var clamped_tier: bool = false
	if quality != null:
		quality.is_mobile_platform = is_mobile
		quality.auto_upscale_ceiling = QualityAdapter.Tier.MEDIUM if is_mobile else QualityAdapter.Tier.HIGH
		quality.thermal_min_tier_idx = min_quality_idx
		if int(quality.current_tier) < min_quality_idx and not quality.manual_override:
			quality.apply_tier(min_quality_idx as QualityAdapter.Tier, viewport, false)
			clamped_tier = true

	var cur_ram_mb: float = override_ram_mb if override_ram_mb >= 0.0 else (float(OS.get_static_memory_usage()) / (1024.0 * 1024.0))
	var mem_warn_level: int = 0
	if cur_ram_mb >= ram_budget_mb * 0.95:
		mem_warn_level = 2
	elif cur_ram_mb >= ram_budget_mb * 0.82:
		mem_warn_level = 1
	if mem_warn_level > 0:
		trim_events_emitted += 1
		if EventBus != null:
			EventBus.memory_pressure_warning.emit(mem_warn_level)

	return {
		"thermal_state": STATE_NAMES[int(thermal_state)],
		"battery_percent": battery_percent,
		"on_battery": on_battery,
		"target_fps_cap": target_fps_cap,
		"thermal_min_tier_idx": min_quality_idx,
		"clamped_tier": clamped_tier,
		"memory_warning_level": mem_warn_level,
	}
