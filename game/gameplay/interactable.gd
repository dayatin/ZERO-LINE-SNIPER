class_name Interactable
extends Node3D

## Base world interaction component (doors, range switches, supply caches, anchors).
## Emits concrete state changes without hardcoded stub logic.

signal interacted(actor: Node, new_state: bool)

@export var prompt_label: String = "Use"
@export var one_shot: bool = false
@export var is_active: bool = false

var interaction_count: int = 0
var enabled: bool = true


func can_interact(_actor: Node) -> bool:
	if not enabled:
		return false
	if one_shot and interaction_count > 0:
		return false
	return true


func get_prompt_text() -> String:
	var state_suffix: String = " [ON]" if is_active else ""
	return "%s%s" % [prompt_label, state_suffix]


func interact(actor: Node) -> bool:
	if not can_interact(actor):
		return false
	is_active = not is_active
	interaction_count += 1
	interacted.emit(actor, is_active)
	if EventBus != null:
		EventBus.world_interaction_triggered.emit(name, is_active)
	return true
