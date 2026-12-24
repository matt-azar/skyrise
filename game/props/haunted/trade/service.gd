class_name HauntedService
## Josiah's service in the chapel: which of its steps are done. The steps can be
## done in any order, except for the lid. Each tells the house &"service" {"step"}.

const PATH := "res://data/haunted_trade.json"

static var _data: Dictionary = {}


## The words and numbers for the chapel, the showroom and the back hall.
static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(PATH)
	return _data


static func is_done(node: Node, step: String) -> bool:
	var house := HauntedHouse.of(node)
	return house != null and (house.memory.get("service", {}) as Dictionary).has(step)


static func finish(node: Node, step: String) -> void:
	var house := HauntedHouse.of(node)
	if house == null or is_done(node, step):
		return
	(house.memory.get_or_add("service", {}) as Dictionary)[step] = true
	house.tell(&"service", {"step": step})


## True once only the lid is left.
static func is_ready(node: Node) -> bool:
	for step: Dictionary in data().steps:
		if step.id != "lid" and not is_done(node, step.id):
			return false
	return true


## Calls `action` now if saves are loaded, or as soon as they are.
static func when_restored(node: Node, action: Callable) -> void:
	var house := HauntedHouse.of(node)
	if house == null or house.is_restored:
		action.call()
	else:
		house.restored.connect(action)
