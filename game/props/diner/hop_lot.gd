class_name DinerHopLot
extends Prop
## Whoever is out there on the lot, and hungry. One car at a time asks for service with
## its horn and lights, once, and then waits as long as it takes. An order post or the
## car's own window takes the order.
##
## The group DinerHopStand.LISTENERS hears `calls_changed()` when a car starts or stops
## asking.

const ORDERS := "res://data/diner/hop_orders.json"
const TURNS: Array[int] = [4, 1, 9, 6, 10] # Who asks after whom
const FIRST := 25.0 # Seconds before the first asks
const BETWEEN := 50.0

static var _data: Dictionary = {}

## The space that wants to order, or 0.
var calling := 0
var windows: Dictionary[int, DinerHopWindow] = {}

var _cars: Dictionary[int, Node3D] = {}
var _wait := FIRST
var _saved: Dictionary = {}
var _voice: Voice


static func of(node: Node) -> DinerHopLot:
	return node.get_tree().get_first_node_in_group(&"diner_hop_lot") as DinerHopLot if node.is_inside_tree() else null


static func about(space: int) -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(ORDERS).cars
	return _data.get(str(space), {})


func _ready() -> void:
	add_to_group(&"diner_hop_lot")
	remember()
	_voice = Voice.add_to(self)
	_voice.top_level = true
	_voice.earshot = 14.0
	FloorManager.when_complete(_find_cars)
	var clock := Timer.new()
	clock.wait_time = 1.0
	clock.autostart = true
	clock.timeout.connect(_tick)
	add_child(clock)


func _find_cars() -> void:
	for car: Node in get_tree().get_nodes_in_group(&"diner_cars"):
		var space := int(car.get(&"space"))
		if space == 0 or windows.has(space):
			continue
		var window := DinerHopWindow.new()
		window.name = "HopWindow"
		window.space = space
		window.lot = self
		(car.call(&"window") as Node3D).add_child(window)
		windows[space] = window
		_cars[space] = car as Node3D
	_put_back()


func _tick() -> void:
	if calling > 0 or windows.is_empty() or is_busy():
		return
	_wait -= 1.0
	if _wait <= 0.0:
		call_from(next())


## True while a car waits for its food, or is not done with it.
func is_busy() -> bool:
	var diner := Diner.of(self)
	for space: int in windows:
		if windows[space].eating or windows[space].tip > 0 or (diner != null and not diner.order_at("car:%d" % space).is_empty()):
			return true
	return false


## Who asks next.
func next() -> int:
	var turn := DinerHop.count(self, "calls")
	for i: int in TURNS.size():
		var space := TURNS[(turn + i) % TURNS.size()]
		if windows.has(space) and windows[space].tray == null:
			return space
	return 0


## A car asks for service. Ivy never uses the horn.
func call_from(space: int) -> void:
	_wait = BETWEEN
	if space == 0 or not windows.has(space):
		return
	calling = space
	if space != 10:
		_horn(space)
	_flash(space, 2)
	_tell()


func _horn(space: int) -> void:
	if _cars[space].has_method(&"honk"):
		_cars[space].call(&"honk")
	else:
		windows[space].sound("diner_hop_horn")


## The car's lights go off and on, or on and off.
func _flash(space: int, times: int) -> void:
	var car := _cars[space]
	if not car.has_method(&"toggle_lights") or String(car.get(&"battery")) == "dead":
		return
	var tween := create_tween()
	for i: int in times * 2:
		tween.tween_callback(func() -> void:
			if is_instance_valid(car):
				car.call(&"toggle_lights"))
		tween.tween_interval(0.35)


func _order_of(space: int) -> Dictionary:
	var orders: Array = about(space).orders
	return orders[int((DinerHop.shift(self).get("turns", {}) as Dictionary).get(str(space), 0)) % orders.size()]


## Takes the order of whoever is calling. They speak at `at`, from `from`'s origin.
func answer(from: Node3D, at := Vector3.ZERO) -> void:
	if calling == 0:
		return
	var diner := Diner.of(self)
	var wants := _order_of(calling)
	var items: Array[String] = []
	items.assign(wants.items)
	if diner == null or diner.order("car:%d" % calling, items, String(wants.note)).is_empty():
		say("full", from, at)
		return
	say(String(wants.say), from, at)
	calling = 0
	DinerHop.add(self, "calls")
	_tell()


## Says again what is still waited for. False if nobody waits.
func repeat(from: Node3D, at := Vector3.ZERO) -> bool:
	var diner := Diner.of(self)
	for space: int in windows:
		if diner != null and not diner.order_at("car:%d" % space).is_empty():
			say(String(_order_of(space).say), from, at)
			return true
	return false


func say(line: String, from: Node3D, at := Vector3.ZERO) -> void:
	_voice.global_position = from.to_global(at)
	_voice.speak("diner_hop/" + line)


## What is written on the note, for a car that has just been served.
func thanks(space: int) -> String:
	return String(_order_of(space).get("thanks", ""))


func served(space: int) -> void:
	_wait = BETWEEN
	var shift := DinerHop.shift(self)
	var turns: Dictionary = shift.get_or_add("turns", {})
	turns[str(space)] = int(turns.get(str(space), 0)) + 1
	_flash(space, 1)
	_tell()


## They are done, and one blink says so.
func finished(space: int) -> void:
	_flash(space, 1)


func _tell() -> void:
	get_tree().call_group(DinerHopStand.LISTENERS, &"calls_changed")


func capture() -> Variant:
	var state := {}
	for space: int in windows:
		state[str(space)] = windows[space].capture()
	return {"calling": calling, "windows": state if not windows.is_empty() else _saved}


func restore(state: Variant) -> void:
	calling = int((state as Dictionary).get("calling", 0))
	_saved = (state as Dictionary).get("windows", {})
	if not windows.is_empty():
		_put_back()


func _put_back() -> void:
	for space: String in _saved:
		if windows.has(int(space)):
			windows[int(space)].restore(_saved[space])
	_saved = {}
	if calling > 0 and not windows.has(calling):
		calling = 0
	_tell()
