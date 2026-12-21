class_name ShaderPrewarmer
extends RefCounted

## Compiles critical PBR and custom shaders during load/bootstrap to eliminate
## first-frame Vulkan/Metal pipeline compilation spikes observed in Stage 0.2.


const CORE_SHADER_PATHS := [
	"res://world/shaders/foliage_wind_sway.gdshader",
	"res://world/shaders/horizon_mountain.gdshader",
	"res://world/shaders/optic_coated_glass.gdshader",
	"res://world/shaders/realistic_water.gdshader",
	"res://world/shaders/scope_lens.gdshader",
	"res://world/shaders/sky_volumetric_clouds.gdshader",
	"res://world/shaders/terrain_biome_splat.gdshader",
]

var prewarmed_shader_count: int = 0


func prewarm_core_shaders(host_node: Node3D = null) -> Dictionary:
	var mats: Array[Material] = []
	var missing: Array[String] = []
	for path: String in CORE_SHADER_PATHS:
		if not ResourceLoader.exists(path):
			missing.append(path)
			continue
		var sh := ResourceLoader.load(path) as Shader
		if sh == null:
			missing.append(path)
			continue
		var sm := ShaderMaterial.new()
		sm.shader = sh
		mats.append(sm)
	prewarmed_shader_count = mats.size()
	var res: Dictionary = warmup_materials(host_node, mats)
	res["shaders_loaded"] = mats.size()
	res["missing"] = missing
	return res


func warmup_materials(host_node: Node3D, materials: Array[Material]) -> Dictionary:
	var start_us: int = Time.get_ticks_usec()
	var compiled: int = 0
	if host_node == null or DisplayServer.get_name() == "headless":
		var elapsed_headless: float = float(Time.get_ticks_usec() - start_us) / 1000.0
		return {"compiled": materials.size(), "duration_ms": elapsed_headless, "headless": true}

	var box := ProceduralMeshLibrary.create_beveled_box_mesh(Vector3(0.1, 0.1, 0.1))
	var temp_nodes: Array[MeshInstance3D] = []
	for mat: Material in materials:
		if mat == null:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.material_override = mat
		mi.position = Vector3(0.0, -500.0, 0.0)
		host_node.add_child(mi)
		temp_nodes.append(mi)
		compiled += 1

	# Clean up on idle frame after first render submission
	for mi: MeshInstance3D in temp_nodes:
		mi.queue_free()

	var duration_ms: float = float(Time.get_ticks_usec() - start_us) / 1000.0
	return {"compiled": compiled, "duration_ms": snappedf(duration_ms, 0.01), "headless": false}
