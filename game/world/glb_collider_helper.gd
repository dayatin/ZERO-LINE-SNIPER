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

	if "LOD1" in upper or "LOD2" in upper:
		mi.visible = false
		return

	if mi.mesh != null:
		for s_idx: int in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.mesh.surface_get_material(s_idx)
			if mat != null and not (mat in materials):
				materials.append(mat)
