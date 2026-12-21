class_name OcclusionCullerBuilder
extends Node3D

## Builds conservative BoxOccluder3D OccluderInstance3D proxies around solid structures,
## cliffs, bunkers, and shipping containers for Godot 4 CPU/GPU occlusion culling (Subphase P31.3).

var occluder_nodes: Array[OccluderInstance3D] = []


func add_box_occluder(occ_name: String, center_pos: Vector3, box_size: Vector3, rot_y_deg: float = 0.0) -> OccluderInstance3D:
	var occ := OccluderInstance3D.new()
	occ.name = occ_name
	var box := BoxOccluder3D.new()
	box.size = Vector3(maxf(box_size.x, 0.5), maxf(box_size.y, 0.5), maxf(box_size.z, 0.5))
	occ.occluder = box
	occ.position = center_pos
	occ.rotation_degrees = Vector3(0.0, rot_y_deg, 0.0)
	add_child(occ)
	occluder_nodes.append(occ)
	return occ


func add_box_occluder_for_node(target: Node3D, shrink_factor: float = 0.86, min_extent_m: float = 2.0) -> OccluderInstance3D:
	if target == null:
		return null
	var merged: AABB = AABB()
	var has_bounds: bool = false
	var stack: Array[Node] = [target]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch: Node in n.get_children():
			stack.append(ch)
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			var uname: String = mi.name.to_upper()
			if mi.mesh != null and not ("COL" in uname or "LOD1" in uname or "LOD2" in uname or "LOD3" in uname):
				var local_aabb: AABB = mi.get_aabb()
				var scaled_size: Vector3 = local_aabb.size * target.scale.abs()
				if not has_bounds:
					merged = AABB(local_aabb.position * target.scale.abs(), scaled_size)
					has_bounds = true
				else:
					merged = merged.merge(AABB(local_aabb.position * target.scale.abs(), scaled_size))
	if not has_bounds:
		return null
	var s: float = clampf(shrink_factor, 0.5, 1.0)
	var occ_size: Vector3 = merged.size * s
	if occ_size.x < min_extent_m and occ_size.z < min_extent_m:
		return null
	var center_offset: Vector3 = merged.position + merged.size * 0.5
	var center_world: Vector3 = target.position + Basis(Vector3.UP, target.rotation.y) * center_offset
	return add_box_occluder(target.name + "_Occluder", center_world, occ_size, target.rotation_degrees.y)


func get_occluder_count() -> int:
	return occluder_nodes.size()
