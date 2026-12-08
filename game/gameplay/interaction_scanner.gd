class_name InteractionScanner
extends RefCounted

## Eye-forward physics scanner detecting Interactable targets within 2.6 m.

const MAX_INTERACT_DISTANCE := 2.6

var current_target: Interactable = null
var current_prompt: String = ""


func scan(
	space_state: PhysicsDirectSpaceState3D,
	eye_world: Vector3,
	look_dir: Vector3,
	actor: Node,
	exclude_rids: Array[RID] = []
) -> Interactable:
	var prev_target: Interactable = current_target
	var prev_prompt: String = current_prompt
	current_target = null
	current_prompt = ""

	if space_state != null and look_dir.length_squared() > 0.001:
		var query := PhysicsRayQueryParameters3D.create(
			eye_world,
			eye_world + look_dir.normalized() * MAX_INTERACT_DISTANCE
		)
		query.exclude = exclude_rids
		query.collide_with_areas = true
		query.collide_with_bodies = true
		var hit: Dictionary = space_state.intersect_ray(query)
		if not hit.is_empty():
			var collider: Object = hit.get("collider")
			var found: Interactable = _resolve_interactable(collider)
			if found != null and found.can_interact(actor):
				current_target = found
				current_prompt = found.get_prompt_text()

	if (current_target != prev_target or current_prompt != prev_prompt) and EventBus != null:
		EventBus.interaction_prompt_changed.emit(current_target != null, current_prompt)

	return current_target


func trigger_current(actor: Node) -> bool:
	if current_target == null:
		return false
	var ok: bool = current_target.interact(actor)
	if ok:
		current_prompt = current_target.get_prompt_text() if current_target.can_interact(actor) else ""
		if EventBus != null:
			EventBus.interaction_prompt_changed.emit(not current_prompt.is_empty(), current_prompt)
	return ok


func _resolve_interactable(obj: Object) -> Interactable:
	if obj is Interactable:
		return obj as Interactable
	if obj is Node:
		var n: Node = obj as Node
		if n.get_parent() is Interactable:
			return n.get_parent() as Interactable
		for child: Node in n.get_children():
			if child is Interactable:
				return child as Interactable
	return null
