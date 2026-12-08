class_name GlbColliderHelper
extends RefCounted

## Prepares imported Blender .glb scene instances for real-time Godot 4 gameplay:
## 1. Hides LOD1/LOD2 meshes by default so LOD0 renders cleanly without z-fighting.
## 2. Converts *_COL mesh nodes into real StaticBody3D + Box/Convex colliders and hides
##    the raw collision proxy geometry from rendering.


static func prepare_asset_instance(root_node: Node) -> Array[Material]:
	var collected_materials: Array[Material] = []
	_process_recursive(root_node, collected_materials)
	return collected_materials


static func _process_recursive(node: Node, materials: Array[Material]) -> void:
	for child: Node in node.get_children():
		_process_recursive(child, materials)

	if not (node is MeshInstance3D):
		return

	var mi: MeshInstance3D = node as MeshInstance3D
	var upper: String = mi.name.to_upper()
	var has_auto_col: bool = false
	for c: Node in mi.get_children():
		if c is StaticBody3D:
			has_auto_col = true
			break

	if "COL" in upper or has_auto_col:
		mi.visible = false
		if not has_auto_col and mi.mesh != null:
			var body := StaticBody3D.new()
			body.name = mi.name + "_Body"
			var col_shape := CollisionShape3D.new()
			var shape: Shape3D = mi.mesh.create_convex_shape(true, false)
			col_shape.shape = shape
			body.add_child(col_shape)
			mi.add_child(body)
		return

	if "LOD1" in upper or "LOD2" in upper or "LOD3" in upper:
		mi.visible = false
		return

	if mi.mesh != null:
		for s_idx: int in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.mesh.surface_get_material(s_idx)
			if mat != null and not (mat in materials):
				materials.append(mat)


static func apply_pbr_material_map(root_node: Node, slot_to_mat: Dictionary, use_vertex_ao: bool = true) -> Array[Material]:
	var bound: Array[Material] = []
	if root_node == null or slot_to_mat.is_empty():
		return bound
	_apply_pbr_recursive(root_node, slot_to_mat, use_vertex_ao, bound)
	return bound


static func _apply_pbr_recursive(node: Node, slot_to_mat: Dictionary, use_vertex_ao: bool, bound: Array[Material]) -> void:
	for child: Node in node.get_children():
		_apply_pbr_recursive(child, slot_to_mat, use_vertex_ao, bound)
	if not (node is MeshInstance3D):
		return
	var mi: MeshInstance3D = node as MeshInstance3D
	if mi.mesh == null or "COL" in mi.name.to_upper():
		return
	for s_idx: int in range(mi.mesh.get_surface_count()):
		var cur_mat: Material = mi.mesh.surface_get_material(s_idx)
		if cur_mat == null:
			continue
		var slot_key: String = cur_mat.resource_name
		if slot_key.is_empty():
			continue
		for prefix: Variant in slot_to_mat.keys():
			var prefix_str: String = str(prefix)
			if slot_key == prefix_str or slot_key.begins_with(prefix_str):
				var target_mat: Material = slot_to_mat[prefix] as Material
				if target_mat != null:
					if target_mat is StandardMaterial3D and use_vertex_ao:
						(target_mat as StandardMaterial3D).vertex_color_use_as_albedo = true
					mi.set_surface_override_material(s_idx, target_mat)
					if not bound.has(target_mat):
						bound.append(target_mat)
				break
