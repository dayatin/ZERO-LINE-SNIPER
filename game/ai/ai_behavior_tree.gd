class_name AiBehaviorTree
extends RefCounted

## Deterministic Modular Behavior Tree Runtime (Subphase P28.2).
## Supports Selector, Sequence, UtilitySelector, Condition, Action, Inverter, and Cooldown
## nodes over a shared tactical blackboard Dictionary for zero-overhead headless & live AI.

enum Status {
	SUCCESS = 0,
	FAILURE = 1,
	RUNNING = 2,
}


class BTNode extends RefCounted:
	var node_name: String = ""

	func _init(p_name: String = "") -> void:
		node_name = p_name

	func tick(_ctx: Dictionary, _delta_s: float) -> Status:
		return Status.FAILURE

	func reset() -> void:
		pass


class BTSelector extends BTNode:
	var children: Array[BTNode] = []

	func _init(p_name: String = "Selector", p_children: Array[BTNode] = []) -> void:
		super._init(p_name)
		children = p_children

	func tick(ctx: Dictionary, delta_s: float) -> Status:
		for ch: BTNode in children:
			var st: Status = ch.tick(ctx, delta_s)
			if st != Status.FAILURE:
				return st
		return Status.FAILURE

	func reset() -> void:
		for ch: BTNode in children:
			ch.reset()


class BTSequence extends BTNode:
	var children: Array[BTNode] = []

	func _init(p_name: String = "Sequence", p_children: Array[BTNode] = []) -> void:
		super._init(p_name)
		children = p_children

	func tick(ctx: Dictionary, delta_s: float) -> Status:
		for ch: BTNode in children:
			var st: Status = ch.tick(ctx, delta_s)
			if st != Status.SUCCESS:
				return st
		return Status.SUCCESS

	func reset() -> void:
		for ch: BTNode in children:
			ch.reset()


class BTCondition extends BTNode:
	var predicate: Callable

	func _init(p_name: String, p_predicate: Callable) -> void:
		super._init(p_name)
		predicate = p_predicate

	func tick(ctx: Dictionary, _delta_s: float) -> Status:
		if not predicate.is_valid():
			return Status.FAILURE
		return Status.SUCCESS if bool(predicate.call(ctx)) else Status.FAILURE


class BTAction extends BTNode:
	var action_fn: Callable

	func _init(p_name: String, p_action: Callable) -> void:
		super._init(p_name)
		action_fn = p_action

	func tick(ctx: Dictionary, delta_s: float) -> Status:
		if not action_fn.is_valid():
			return Status.FAILURE
		var st: Status = action_fn.call(ctx, delta_s) as Status
		if st != Status.FAILURE:
			ctx["last_action"] = node_name
		return st


class BTInverter extends BTNode:
	var child: BTNode = null

	func _init(p_name: String, p_child: BTNode) -> void:
		super._init(p_name)
		child = p_child

	func tick(ctx: Dictionary, delta_s: float) -> Status:
		if child == null:
			return Status.FAILURE
		var st: Status = child.tick(ctx, delta_s)
		if st == Status.SUCCESS:
			return Status.FAILURE
		if st == Status.FAILURE:
			return Status.SUCCESS
		return Status.RUNNING

	func reset() -> void:
		if child != null:
			child.reset()


class BTCooldown extends BTNode:
	var child: BTNode = null
	var cooldown_s: float = 5.0
	var remaining_s: float = 0.0

	func _init(p_name: String, p_cooldown_s: float, p_child: BTNode) -> void:
		super._init(p_name)
		cooldown_s = maxf(p_cooldown_s, 0.0)
		child = p_child

	func tick(ctx: Dictionary, delta_s: float) -> Status:
		remaining_s = maxf(remaining_s - maxf(delta_s, 0.0), 0.0)
		if child == null or remaining_s > 0.0:
			return Status.FAILURE
		var st: Status = child.tick(ctx, delta_s)
		if st == Status.SUCCESS:
			remaining_s = cooldown_s
		return st

	func reset() -> void:
		remaining_s = 0.0
		if child != null:
			child.reset()


class BTUtilitySelector extends BTNode:
	var entries: Array[Dictionary] = [] # [{"node": BTNode, "score_fn": Callable}]

	func _init(p_name: String = "UtilitySelector") -> void:
		super._init(p_name)

	func add_option(node: BTNode, score_fn: Callable) -> void:
		entries.append({"node": node, "score_fn": score_fn})

	func tick(ctx: Dictionary, delta_s: float) -> Status:
		var best_node: BTNode = null
		var best_score: float = 0.0
		for e: Dictionary in entries:
			var fn: Callable = e["score_fn"]
			var sc: float = float(fn.call(ctx)) if fn.is_valid() else 0.0
			if sc > best_score:
				best_score = sc
				best_node = e["node"] as BTNode
		if best_node == null:
			return Status.FAILURE
		ctx["utility_score"] = snappedf(best_score, 0.01)
		return best_node.tick(ctx, delta_s)

	func reset() -> void:
		for e: Dictionary in entries:
			var n: BTNode = e["node"] as BTNode
			if n != null:
				n.reset()


var root: BTNode = null
var last_status: Status = Status.FAILURE
var tick_count: int = 0


func _init(p_root: BTNode = null) -> void:
	root = p_root


func step(ctx: Dictionary, delta_s: float) -> Status:
	if root == null:
		last_status = Status.FAILURE
		return last_status
	tick_count += 1
	last_status = root.tick(ctx, delta_s)
	return last_status


func reset() -> void:
	last_status = Status.FAILURE
	tick_count = 0
	if root != null:
		root.reset()
