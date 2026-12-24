class_name Diner
extends Node
## What the parts of the Comet Diner and Drive-In share: orders, tips and news that
## one part has for another. It lives in floors/diner/floor.tscn.
##
## Nobody is here, and somebody is always hungry. An order belongs to a place, such as
## "car:3", "stool:2" or "booth:1", and is served when a tray or a dish with everything
## on it is set down there. Keep long-lived state in `memory`, which is saved. It is
## filled in after every prop's _ready, so wait for `restored` before relying on it.

## Something happened that other parts may care about. The list is in docs/diner.md.
signal news(what: StringName, about: Dictionary)
signal restored
## The orders or the tips changed.
signal changed
## A new order came in. {"number", "place", "items", "note"}
signal ordered(order: Dictionary)
## An order was served. `served` is what `serve` returned.
signal served(order: Dictionary, result: Dictionary)

const GROUP := &"diner"
const MENU := "res://data/diner/menu.json"
const MOST_ORDERS := 6

static var _menu: Dictionary = {}

var memory: Dictionary = {}
var is_restored := false


## The diner a node is part of, or null, such as in a test of one prop.
static func of(node: Node) -> Diner:
	return node.get_tree().get_first_node_in_group(GROUP) as Diner if node.is_inside_tree() else null


## What the menu says about a dish: title, lingo, from, price and steps.
static func item(id: String) -> Dictionary:
	return menu().get(id, {})


static func menu() -> Dictionary:
	if _menu.is_empty():
		_menu = (JSON.parse_string(FileAccess.get_file_as_string(MENU)) as Dictionary).items
	return _menu


## 135 as "$1.35", and 35 as "35¢".
static func money(cents: int) -> String:
	return "%d¢" % cents if cents < 100 else "$%d.%02d" % [cents / 100, cents % 100]


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	add_to_group(FloorManager.PERSIST)
	FloorManager.when_complete(_start)


func _start() -> void:
	if not is_restored: # Nothing was saved yet.
		is_restored = true
		restored.emit()


func capture() -> Variant:
	return memory


func restore(state: Variant) -> void:
	memory = (state as Dictionary).duplicate(true)
	is_restored = true
	restored.emit()
	changed.emit()


func tell(what: StringName, about: Dictionary = {}) -> void:
	news.emit(what, about)


## The orders waiting, oldest first.
func orders() -> Array:
	return memory.get_or_add("orders", [])


## The order a place waits for, or empty.
func order_at(place: String) -> Dictionary:
	for order: Dictionary in orders():
		if order.place == place:
			return order
	return {}


## Takes an order. Returns it, or empty if that place already waits or the wheel is full.
func order(place: String, items: Array[String], note := "") -> Dictionary:
	if items.is_empty() or orders().size() >= MOST_ORDERS or not order_at(place).is_empty():
		return {}
	var number := int(memory.get("next_order", 101))
	memory["next_order"] = number + 1
	var made := {"number": number, "place": place, "items": Array(items), "note": note}
	orders().append(made)
	ordered.emit(made)
	changed.emit()
	return made


## Serves a place with some dishes, each a DinerDish's `data`. Returns
## {"right": all of it is there, "missing": [ids], "extra": [ids], "quality": 0 to 1, "tip": cents},
## or empty if nobody there waits. An order with something missing goes on waiting.
## Without `pay` the tip is only worked out, for whoever leaves it as coins to pick up.
func serve(place: String, dishes: Array, pay := true) -> Dictionary:
	var waiting := order_at(place)
	if waiting.is_empty():
		return {}
	var missing: Array = (waiting.items as Array).duplicate()
	var extra: Array = []
	var good := 0.0
	var price := 0
	for dish: Dictionary in dishes:
		var id := String(dish.get("item", ""))
		if id in missing and not dish.get("eaten", false):
			missing.erase(id)
			good += float(dish.get("quality", 1.0))
			price += int(item(id).get("price", 0))
		else:
			extra.append(id)
	var result := {"right": missing.is_empty(), "missing": missing, "extra": extra, "quality": 0.0, "tip": 0}
	if missing.is_empty():
		result.quality = good / (waiting.items as Array).size()
		result.tip = maxi(5, roundi(price * 0.2 * result.quality / 5.0) * 5)
		orders().erase(waiting)
		memory["served"] = count_served() + 1
		if pay:
			add_tip(result.tip)
		served.emit(waiting, result)
		changed.emit()
	return result


func count_served() -> int:
	return int(memory.get("served", 0))


## Tips so far, in cents.
func tips() -> int:
	return int(memory.get("tips", 0))


func add_tip(cents: int) -> void:
	memory["tips"] = maxi(tips() + cents, 0)
	changed.emit()


## True if the player could see a change at this point. Let things happen only behind their back.
func is_watched(point: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(point):
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, point, 1)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (hit.position as Vector3).distance_to(point) < 0.8


## Calls `action` once, as soon as nobody can see `at`, a point from the prop's origin.
static func when_unseen(prop: Node3D, at: Vector3, action: Callable) -> void:
	var timer := Timer.new()
	timer.name = "Unseen"
	timer.wait_time = 0.4
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		var diner := of(prop)
		if diner == null or not diner.is_watched(prop.to_global(at)):
			timer.queue_free()
			timer.stop()
			action.call())
	prop.add_child(timer)
