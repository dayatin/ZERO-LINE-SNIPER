class_name TerrainBiomeSpec
extends Resource

## Data-driven Terrain & Atmospheric Biome Configuration (Stage 4.1).
## Couples terrain splat/elevation shading parameters with atmospheric air-density
## defaults for BallisticsSolver across Boreal Alpine, Arid Canyon, and Sub-Arctic biomes.

const BIOME_DIR := "res://data/biomes/"

@export var id: String = "boreal_alpine"
@export var display_name: String = "Boreal Alpine Ridge"
@export var altitude_m: float = 1650.0
@export var temperature_c: float = 6.0
@export var humidity_pct: float = 52.0
@export var base_wind_mps: Vector3 = Vector3(3.2, 0.0, -1.1)
@export var height_scale_m: float = 18.0
@export var peak_elevation_m: float = 12.5
@export var cliff_slope_threshold: float = 0.72
@export var color_ground: Color = Color(0.16, 0.21, 0.14, 1.0)
@export var color_rock: Color = Color(0.24, 0.25, 0.26, 1.0)
@export var color_peak: Color = Color(0.68, 0.72, 0.76, 1.0)
@export var roughness_ground: float = 0.90
@export var roughness_rock: float = 0.84
@export var ballistic_material: String = "soil"


static func load_biome(biome_id: String) -> TerrainBiomeSpec:
	var path: String = BIOME_DIR + biome_id + ".json"
	if not FileAccess.file_exists(path):
		return TerrainBiomeSpec.new()
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return TerrainBiomeSpec.new()
	return from_dict(parser.data as Dictionary)


static func from_dict(d: Dictionary) -> TerrainBiomeSpec:
	var spec := TerrainBiomeSpec.new()
	spec.id = str(d.get("id", spec.id))
	spec.display_name = str(d.get("display_name", spec.id))
	spec.altitude_m = float(d.get("altitude_m", spec.altitude_m))
	spec.temperature_c = float(d.get("temperature_c", spec.temperature_c))
	spec.humidity_pct = float(d.get("humidity_pct", spec.humidity_pct))
	var w_arr: Array = d.get("base_wind_mps", [3.2, 0.0, -1.1])
	if w_arr.size() >= 3:
		spec.base_wind_mps = Vector3(float(w_arr[0]), float(w_arr[1]), float(w_arr[2]))
	spec.height_scale_m = float(d.get("height_scale_m", spec.height_scale_m))
	spec.peak_elevation_m = float(d.get("peak_elevation_m", spec.peak_elevation_m))
	spec.cliff_slope_threshold = float(d.get("cliff_slope_threshold", spec.cliff_slope_threshold))
	spec.color_ground = _arr_to_color(d.get("color_ground", []), spec.color_ground)
	spec.color_rock = _arr_to_color(d.get("color_rock", []), spec.color_rock)
	spec.color_peak = _arr_to_color(d.get("color_peak", []), spec.color_peak)
	spec.roughness_ground = float(d.get("roughness_ground", spec.roughness_ground))
	spec.roughness_rock = float(d.get("roughness_rock", spec.roughness_rock))
	spec.ballistic_material = str(d.get("ballistic_material", spec.ballistic_material))
	return spec


static func _arr_to_color(arr: Variant, fallback: Color) -> Color:
	if typeof(arr) != TYPE_ARRAY:
		return fallback
	var a: Array = arr as Array
	if a.size() < 3:
		return fallback
	return Color(float(a[0]), float(a[1]), float(a[2]), float(a[3]) if a.size() >= 4 else 1.0)


func compute_splat_weights(elevation_m: float, normal_y: float) -> Vector3:
	# Returns normalized (ground_weight, rock_weight, peak_weight) summing to 1.0
	var rock_w: float = clampf((cliff_slope_threshold - normal_y) * 5.0 + 0.15, 0.0, 1.0)
	var peak_w: float = clampf((elevation_m - peak_elevation_m) * 0.28, 0.0, 1.0) * (1.0 - rock_w * 0.5)
	var ground_w: float = maxf(1.0 - rock_w - peak_w, 0.0)
	var sum_w: float = maxf(ground_w + rock_w + peak_w, 0.0001)
	return Vector3(ground_w, rock_w, peak_w) / sum_w
