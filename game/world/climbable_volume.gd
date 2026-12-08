class_name ClimbableVolume
extends Area3D

## Vertical ladder / climbing anchor volume (REQ-LOC-001).
## Defines climbable height bounds, facing direction, and top dismount offset.

@export var climb_speed_mps: float = 2.6
@export var top_y_offset: float = 2.8
@export var bottom_y_offset: float = 0.0
@export var top_dismount_forward_offset: float = 0.65


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if body.has_method("set_nearby_climb_volume"):
		body.call("set_nearby_climb_volume", self)


func _on_body_exited(body: Node3D) -> void:
	if body.has_method("clear_nearby_climb_volume"):
		body.call("clear_nearby_climb_volume", self)


func _pos() -> Vector3:
	return global_position if is_inside_tree() else position


func get_world_bottom_y() -> float:
	return _pos().y + bottom_y_offset


func get_world_top_y() -> float:
	return _pos().y + top_y_offset


func get_top_dismount_position() -> Vector3:
	var xform: Transform3D = global_transform if is_inside_tree() else transform
	var forward_dir: Vector3 = -xform.basis.z
	forward_dir.y = 0.0
	if forward_dir.length_squared() < 0.001:
		forward_dir = Vector3(0.0, 0.0, -1.0)
	var p: Vector3 = _pos()
	return Vector3(p.x, get_world_top_y() + 0.05, p.z) + forward_dir.normalized() * top_dismount_forward_offset
