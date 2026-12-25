class_name DinerGrillPass
extends Prop
## The window between the grill and the kitchen, with a place for four plates or trays,
## heat lamps and a bell. Both sides can use it. The origin is on the sill's middle,
## at its height, and +X runs along the wall.

const SPOTS := 4
const STEP := 0.535

## What stands on each spot: {"dish": data}, {"tray": data} or empty.
var on: Array[Dictionary] = [{}, {}, {}, {}]
var lit := true

var _things: Array[Node3D] = [null, null, null, null]
var _handles: Array[Interactable] = []
var _bulbs: MeshInstance3D
var _warmth: OmniLight3D
var _switch: Interactable
var _bell: Node3D


static func spot_at(i: int) -> Vector3:
	return Vector3((i - 1.5) * STEP, 0.022, 0.0)


func _ready() -> void:
	remember()
	for i: int in SPOTS:
		_handles.append(handle("", Vector3(STEP - 0.03, 0.2, 0.42), spot_at(i) + Vector3(0, 0.1, 0), func(player: Player) -> void: _use(i, player)))
	var glow := BowlingAssembly.new()
	for i: int in 3:
		glow.ball(Vector3(0.07, 0.05, 0.07), Vector3((i - 1) * 0.7, 0.418, 0.0), "#ff9a48 r1 g3")
	_bulbs = part(glow.build(), Vector3.ZERO)
	_bulbs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_warmth = lamp(Vector3(0, 0.4, 0), Color("ff9650"), 0.7, 1.7)
	_warmth.distance_fade_begin = 9.0
	_warmth.distance_fade_length = 3.0
	_switch = handle("", Vector3(0.12, 0.12, 0.1), Vector3(1.18, 0.36, 0.13), func(_player: Player) -> void:
		lit = not lit
		sound("diner_grill_switch", Vector3(1.18, 0.36, 0.13), -10.0)
		_show_lamps())
	_bell = pivot(Vector3(-1.02, 0.024, 0.2))
	var bell := BowlingAssembly.new()
	bell.lathe([Vector2(0, 0), Vector2(0.042, 0), Vector2(0.042, 0.006), Vector2(0, 0.007)], Vector3.ZERO, "#17191d r0.4")
	bell.lathe([Vector2(0.036, 0.012), Vector2(0.036, 0.018), Vector2(0.03, 0.032), Vector2(0.015, 0.042), Vector2(0, 0.044)], Vector3.ZERO, "#c9cdd0 r0.15 m0.95")
	bell.cylinder(0.005, 0.014, Vector3(0, 0.05, 0), "#c9cdd0 r0.15 m0.95")
	part(bell.build(), Vector3.ZERO, _bell)
	handle("Ring the bell. Order up", Vector3(0.11, 0.12, 0.11), _bell.position + Vector3(0, 0.04, 0.0), _ring)
	_show_lamps()
	for i: int in SPOTS:
		_show(i)


func capture() -> Variant:
	return {"on": on.duplicate(true), "lit": lit}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	lit = bool(saved.get("lit", true))
	var things: Array = saved.get("on", [])
	for i: int in mini(things.size(), SPOTS):
		on[i] = (things[i] as Dictionary).duplicate(true)
		_show(i)
	_show_lamps()


func _show_lamps() -> void:
	_bulbs.visible = lit
	_warmth.visible = lit
	_switch.prompt = "Turn the heat lamps %s" % ("off" if lit else "on")


## The dishes on a spot, whether loose or on a tray.
func dishes_on(i: int) -> Array:
	return [on[i].dish] if on[i].has("dish") else (on[i].tray as Dictionary).get("dishes", []) if on[i].has("tray") else []


func _use(i: int, player: Player) -> void:
	var hands := Hands.of(player)
	var item := hands.item
	if on[i].is_empty():
		if item is DinerDish:
			on[i] = {"dish": item.data}
		elif item is DinerTray:
			on[i] = {"tray": item.data}
		else:
			Captions.say(self, "Plates and trays go here.")
			return
		hands.discard()
	elif item is DinerTray and on[i].has("dish"):
		if not (item as DinerTray).add(on[i].dish):
			Captions.say(self, "The tray is full.")
			return
		on[i] = {}
		hands.describe()
	elif item is DinerDish and on[i].has("tray"):
		var dishes: Array = (on[i].tray as Dictionary).get_or_add("dishes", [])
		if dishes.size() >= DinerTray.MOST:
			Captions.say(self, "The tray is full.")
			return
		dishes.append(item.data)
		hands.discard()
	elif item == null or not (item is DinerDish or item is DinerTray):
		var thing: Held = DinerDish.new(on[i].dish) if on[i].has("dish") else DinerTray.new(on[i].tray)
		on[i] = {}
		hands.take(thing)
	else:
		Captions.say(self, "Something is there already.")
		return
	sound("diner_grill_china", spot_at(i), -10.0)
	_show(i)


func _show(i: int) -> void:
	if _things[i] != null:
		_things[i].queue_free()
		_things[i] = null
	if not on[i].is_empty():
		var thing: Held = DinerDish.new(on[i].dish) if on[i].has("dish") else DinerTray.new(on[i].tray)
		_things[i] = thing
		add_child(thing)
		thing.position = spot_at(i)
		Blocks.light_from_probes(thing)
	var words := "Set it down here"
	if on[i].has("dish"):
		words = String(Diner.item(String((on[i].dish as Dictionary).get("item", ""))).get("title", "Plate"))
	elif on[i].has("tray"):
		words = (_things[i] as Held).title
	_handles[i].prompt = words


## Rings, and somebody comes for whatever is ready once nobody looks.
func _ring(_player: Player) -> void:
	sound("diner_grill_bell", _bell.position, 0.0)
	var press := create_tween()
	press.tween_property(_bell, "scale:y", 0.88, 0.05)
	press.tween_property(_bell, "scale:y", 1.0, 0.16)
	var order := ready_order()
	var wheel := _wheel()
	if order.is_empty():
		if wheel != null:
			wheel.say(["bell_1", "bell_2", "bell_3"].pick_random())
		return
	if wheel != null:
		wheel.say("up_" + ["1", "2", "3"].pick_random())
	Diner.when_unseen(self, Vector3(0, 0.15, 0), _collect.bind(int(order.number)))


func _wheel() -> DinerGrillWheel:
	for node: Node in get_parent().get_children():
		if node is DinerGrillWheel:
			return node
	return null


## The oldest order whose dishes all stand here, or empty.
func ready_order() -> Dictionary:
	var diner := Diner.of(self)
	if diner == null:
		return {}
	for order: Dictionary in diner.orders():
		var missing: Array = (order.items as Array).duplicate()
		for i: int in SPOTS:
			for dish: Dictionary in dishes_on(i):
				if not dish.get("eaten", false):
					missing.erase(dish.get("item", ""))
		if missing.is_empty():
			return order
	return {}


## Takes an order's dishes away and serves them.
func _collect(number: int) -> void:
	var diner := Diner.of(self)
	var order := ready_order()
	if diner == null or order.is_empty() or int(order.number) != number:
		return
	var wanted: Array = (order.items as Array).duplicate()
	var taken: Array = []
	for i: int in SPOTS:
		var here := dishes_on(i)
		for dish: Dictionary in here.duplicate():
			if dish.get("item", "") in wanted and not dish.get("eaten", false):
				wanted.erase(dish.item)
				taken.append(dish)
				if on[i].has("dish"):
					on[i] = {}
				else:
					here.erase(dish)
		_show(i)
	diner.serve(order.place, taken)
	sound("diner_grill_china", Vector3.ZERO, -14.0)
