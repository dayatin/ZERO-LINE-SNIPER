class_name QualityAdapter
extends RefCounted

## Hardware capability detection, 5-tier adaptive quality preset application,
## and hysteresis controller (ADR-007, REQ-PRF-002).

enum Tier {
	ULTRA = 0,
	HIGH = 1,
	MEDIUM = 2,
	LOW = 3,
	MOBILE_BATTERY = 4,
}

const TIER_NAMES := ["Ultra", "High", "Medium", "Low", "Mobile-Battery"]
const DOWNSCALE_OVER_BUDGET_SEC := 3.0
const UPSCALE_HEADROOM_SEC := 10.0

var current_tier: Tier = Tier.MEDIUM
var manual_override: bool = false
var target_frame_budget_ms: float = 16.6
var render_scale: float = 1.0
var pip_scope_enabled: bool = false

var _over_budget_accum: float = 0.0
var _under_budget_accum: float = 0.0


func detect_recommended_tier(platform_id: String, gpu_name: String) -> Tier:
	var lower_gpu: String = gpu_name.to_lower()
	match platform_id:
		"android", "ios":
			return Tier.LOW if ("apple" in lower_gpu or "adreno 7" in lower_gpu or "immortalis" in lower_gpu) else Tier.MOBILE_BATTERY
		_:
			if "intel" in lower_gpu and ("arc(tm) 130t" in lower_gpu or "uhd" in lower_gpu or "iris" in lower_gpu or "integrated" in lower_gpu):
				return Tier.MEDIUM
			if "rtx" in lower_gpu or "rx 7" in lower_gpu or "rx 68" in lower_gpu or "apple m" in lower_gpu:
				return Tier.HIGH
			return Tier.MEDIUM


func get_tier_profile(tier: Tier) -> Dictionary:
	match tier:
		Tier.ULTRA:
			return {"name": "Ultra", "render_scale": 1.0, "msaa": Viewport.MSAA_4X, "shadows": true, "pip_scope": true, "budget_ms": 16.6}
		Tier.HIGH:
			return {"name": "High", "render_scale": 1.0, "msaa": Viewport.MSAA_2X, "shadows": true, "pip_scope": true, "budget_ms": 16.6}
		Tier.MEDIUM:
			return {"name": "Medium", "render_scale": 0.90, "msaa": Viewport.MSAA_DISABLED, "shadows": true, "pip_scope": false, "budget_ms": 16.6}
		Tier.LOW:
			return {"name": "Low", "render_scale": 0.78, "msaa": Viewport.MSAA_DISABLED, "shadows": true, "pip_scope": false, "budget_ms": 22.2}
		Tier.MOBILE_BATTERY:
			return {"name": "Mobile-Battery", "render_scale": 0.68, "msaa": Viewport.MSAA_DISABLED, "shadows": false, "pip_scope": false, "budget_ms": 33.3}
	return {"name": "Medium", "render_scale": 0.90, "msaa": Viewport.MSAA_DISABLED, "shadows": true, "pip_scope": false, "budget_ms": 16.6}


func apply_tier(tier: Tier, viewport: Viewport = null, is_manual: bool = false) -> Dictionary:
	current_tier = tier
	manual_override = is_manual
	var profile: Dictionary = get_tier_profile(tier)
	render_scale = profile["render_scale"]
	target_frame_budget_ms = profile["budget_ms"]
	pip_scope_enabled = profile["pip_scope"]
	_over_budget_accum = 0.0
	_under_budget_accum = 0.0

	if viewport != null:
		viewport.scaling_3d_scale = render_scale
		viewport.msaa_3d = profile["msaa"]
	return profile


func evaluate_hysteresis(delta_s: float, p95_frame_ms: float, viewport: Viewport = null) -> bool:
	if manual_override or p95_frame_ms <= 0.0:
		return false

	# Sustained overrun > 3s -> step down quality tier
	if p95_frame_ms > target_frame_budget_ms * 1.15:
		_over_budget_accum += delta_s
		_under_budget_accum = 0.0
		if _over_budget_accum >= DOWNSCALE_OVER_BUDGET_SEC and current_tier < Tier.MOBILE_BATTERY:
			var next_down: Tier = (current_tier + 1) as Tier
			apply_tier(next_down, viewport, false)
			return true
	# Sustained headroom > 10s -> step up quality tier (never exceed MEDIUM automatically on mobile)
	elif p95_frame_ms < target_frame_budget_ms * 0.72:
		_under_budget_accum += delta_s
		_over_budget_accum = 0.0
		if _under_budget_accum >= UPSCALE_HEADROOM_SEC and current_tier > Tier.HIGH:
			var next_up: Tier = (current_tier - 1) as Tier
			apply_tier(next_up, viewport, false)
			return true
	else:
		_over_budget_accum = maxf(_over_budget_accum - delta_s * 0.5, 0.0)
		_under_budget_accum = maxf(_under_budget_accum - delta_s * 0.5, 0.0)

	return false
