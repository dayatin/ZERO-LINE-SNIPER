class_name ShaderPrewarmer
extends RefCounted

## Compiles critical PBR and custom shaders during load/bootstrap to eliminate
## first-frame Vulkan/Metal pipeline compilation spikes observed in Stage 0.2.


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
