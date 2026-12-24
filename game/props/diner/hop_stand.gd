class_name DinerHopStand
extends Prop
## A place for one tray. The player sets a tray here, adds dishes to it one at a time
## and lifts it again, all by using it with something in the hands.
##
## FOR OTHER AREAS: put the kind `diner_hop_stand` on the floor for a folding stand,
## or `diner_hop_spot` for a place on a counter: nothing to see, with `y` as the height
## of the counter's top and 0.6 by 0.42 m kept free. From code, make one with
## `DinerHopStand.make_spot(parent, at)`, and give it capture and restore through yours.
## `tray` is the DinerTray on it, or null. To take what a customer was brought:
##
##   stand.tray_changed.connect(func() -> void:
##       if stand.tray != null:
##           Diner.of(self).serve("booth:2", stand.tray.dishes()))
##
## Every stand tells the group LISTENERS `tray_changed(stand)`, so that the "Order up"
## lamp lights when a tray holds all of an order.

signal tray_changed

const LISTENERS := &"diner_hop_listeners"
const STANDS := &"diner_hop_stands"

## How high the tray stands above the prop's origin.
@export var height := 0.86
## An empty tray stands here from the beginning.
@export var ready_tray := false

var tray: DinerTray

var _place: Interactable
var _edges: Array[Interactable] = []


static func make_spot(parent: Node3D, at: Vector3, yaw := 0.0) -> DinerHopStand:
	var made := DinerHopStand.new()
	made.height = 0.0
	made.position = at
	made.rotation.y = yaw
	made.set_meta(&"kept_by_parent", true)
	parent.add_child(made)
	return made


func _ready() -> void:
	_set_up()
	if not has_meta(&"kept_by_parent"):
		remember()


func _set_up() -> void:
	add_to_group(STANDS)
	_place = handle("Lift the tray", Vector3(0.52, 0.2, 0.36), Vector3(0, height + 0.1, 0), _use)
	for side: float in [-1.0, 1.0]: # The tray's near edge, from either side
		_edges.append(handle("", Vector3(0.4, 0.05, 0.07), Vector3(0, height + 0.02, side * 0.215), _take_dish))
	DinerHopNear.watch(self, 3.0, _describe)
	if ready_tray:
		_hold(DinerTray.new({}))
	_describe(null)


## Something that is ready for use, or that lets the player aim at what is behind it.
static func enable(thing: Interactable, prompt: String) -> void:
	thing.prompt = prompt
	thing.enabled = not prompt.is_empty()
	thing.collision_layer = Interactable.LAYER if thing.enabled else 0


func _describe(player: Player) -> void:
	var held := Hands.of(player).item if player != null else null
	enable(_place, _offer(held))
	var last := "" if tray == null or held != null or tray.dishes().is_empty() or not _may_take() else "Take the " + _title(tray.dishes()[-1])
	for edge: Interactable in _edges:
		enable(edge, last)


static func _title(dish: Dictionary) -> String:
	return String(Diner.item(dish.get("item", "")).get("title", "plate")).to_lower()


## What using it would do now, or "" for nothing.
func _offer(held: Held) -> String:
	if held is DinerTray:
		return "Set the tray down" if tray == null else "Swap trays" if _may_take() else ""
	if held is DinerDish:
		return "" if tray == null else "Put it on the tray" if tray.dishes().size() < DinerTray.MOST else "The tray is full"
	return "Lift the tray" if held == null and tray != null and _may_take() else ""


## False while whoever it belongs to is not done with it.
func _may_take() -> bool:
	return true


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item is DinerTray:
		var theirs := hands.give() as DinerTray
		var mine := _let_go() if tray != null and _may_take() else null
		_hold(theirs)
		if mine != null:
			hands.take(mine)
	elif hands.item is DinerDish and tray != null:
		if not tray.add(hands.item.data):
			Captions.say(self, "The tray is full.")
			return
		hands.discard()
		sound("diner_hop_plate", Vector3.UP * height, -9.0, randf_range(0.94, 1.06))
	elif hands.item == null and tray != null and _may_take():
		hands.take(_let_go())
		sound("diner_hop_tray_up", Vector3.UP * height, -10.0)
	else:
		return
	_describe(player)
	_changed()


func _take_dish(player: Player) -> void:
	if tray == null or tray.dishes().is_empty() or Hands.of(player).item != null:
		return
	Hands.of(player).take(DinerDish.new(tray.take_last()))
	sound("diner_hop_plate", Vector3.UP * height, -12.0, 1.1)
	_describe(player)
	_changed()


func _hold(new_tray: DinerTray) -> void:
	tray = new_tray
	add_child(tray)
	tray.transform = Transform3D(Basis.IDENTITY, Vector3.UP * height)
	Blocks.light_from_probes(tray)
	if is_inside_tree():
		sound("diner_hop_tray_down", Vector3.UP * height, -8.0)


func _let_go() -> DinerTray:
	var gone := tray
	tray = null
	remove_child(gone)
	return gone


func _changed() -> void:
	tray_changed.emit()
	get_tree().call_group(LISTENERS, &"tray_changed", self)


## True if everything in an order is on the tray, and nobody has eaten it.
func holds(order: Dictionary) -> bool:
	if tray == null or order.is_empty():
		return false
	var missing: Array = (order.items as Array).duplicate()
	for dish: Dictionary in tray.dishes():
		if not dish.get("eaten", false):
			missing.erase(String(dish.get("item", "")))
	return missing.is_empty()


func capture() -> Variant:
	return {"tray": tray.data.duplicate(true) if tray != null else {}}


func restore(state: Variant) -> void:
	if tray != null:
		_let_go().queue_free()
	var kept: Dictionary = (state as Dictionary).get("tray", {})
	if kept.has("dishes"):
		_hold(DinerTray.new(kept.duplicate(true)))
	_describe(null)
	_changed()
