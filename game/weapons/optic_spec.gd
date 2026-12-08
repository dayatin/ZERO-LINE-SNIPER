class_name OpticSpec
extends Resource

## Data-driven optical sight specification (FFP/SFP, MIL/MOA, turret clicks, glint).

@export var id: String = ""
@export var display_name: String = ""
@export var focal_plane: String = "FFP" # "FFP" or "SFP"
@export var reticle_unit: String = "MIL" # "MIL" or "MOA"
@export var min_magnification: float = 4.0
@export var max_magnification: float = 16.0
@export var zoom_steps: Array[float] = [4.0, 8.0, 12.0, 16.0]
@export var reference_magnification: float = 16.0
@export var click_value: float = 0.1 # 0.1 MIL or 0.25 MOA
@export var max_elevation_clicks: int = 140
@export var max_windage_clicks: int = 60
@export var glint_factor: float = 0.85
@export var supports_illumination: bool = true
@export var eye_relief_tolerance: float = 0.80


static func from_dict(d: Dictionary) -> OpticSpec:
	var spec := OpticSpec.new()
	spec.id = str(d.get("id", ""))
	spec.display_name = str(d.get("display_name", spec.id))
	spec.focal_plane = str(d.get("focal_plane", "FFP"))
	spec.reticle_unit = str(d.get("reticle_unit", "MIL"))
	spec.min_magnification = float(d.get("min_magnification", 4.0))
	spec.max_magnification = float(d.get("max_magnification", 16.0))
	spec.zoom_steps.clear()
	var raw_steps: Variant = d.get("zoom_steps", [4.0, 8.0, 16.0])
	if typeof(raw_steps) == TYPE_ARRAY:
		for item: Variant in (raw_steps as Array):
			spec.zoom_steps.append(float(item))
	if spec.zoom_steps.is_empty():
		spec.zoom_steps.append(spec.min_magnification)
	spec.reference_magnification = float(d.get("reference_magnification", spec.max_magnification))
	spec.click_value = float(d.get("click_value", 0.1))
	spec.max_elevation_clicks = int(d.get("max_elevation_clicks", 140))
	spec.max_windage_clicks = int(d.get("max_windage_clicks", 60))
	spec.glint_factor = float(d.get("glint_factor", 0.85))
	spec.supports_illumination = bool(d.get("supports_illumination", true))
	spec.eye_relief_tolerance = float(d.get("eye_relief_tolerance", 0.80))
	return spec
