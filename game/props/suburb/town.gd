class_name SuburbTown
extends Prop
## What Evening Acres shares: the hour on the painted sky, which lamps are lit,
## small news between the houses, and what is remembered.
##
##   var town := SuburbTown.of(self)
##   town.lamp_turned.connect(...)   town.tell(&"doorbell", {"at": "6"})
##
## Lamps come on by themselves in the evening and go off in the morning, one at a
## time and only where the player isn't looking.

signal hour_changed(hour: Hour)
signal lamp_turned(id: String, on: bool)
signal news(what: StringName, about: Dictionary)

## WORN is the one whose label came off.
enum Hour { DAWN, NOON, EVENING, NIGHT, WORN }

const GROUP := &"suburb_town"
const PACE := 11.0 # Seconds between lamps.

var hour := Hour.EVENING
## At first, only these two are lit.
var lamps: Dictionary[String, bool] = {"w_bed_side": true, "porch_4": true}
## Anything a prop wants kept for the whole floor.
var memory: Dictionary = {}

var _places: Dictionary[String, Node3D] = {}
var _order: Array[String] = []


static func of(node: Node) -> SuburbTown:
	return node.get_tree().get_first_node_in_group(GROUP) as SuburbTown


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	var timer := Timer.new()
	timer.name = "Pace"
	timer.wait_time = PACE
	timer.autostart = true
	timer.timeout.connect(turn_one)
	add_child(timer)
	FloorManager.when_complete(SuburbStill.settle.bind(get_parent()))


func capture() -> Variant:
	return {"hour": hour, "lamps": lamps, "memory": memory}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	memory = (saved.get("memory", {}) as Dictionary).duplicate(true)
	for id: String in saved.get("lamps", {}):
		lamps[id] = bool(saved.lamps[id])
	for id: String in lamps:
		lamp_turned.emit(id, lamps[id])
	hour = int(saved.get("hour", Hour.EVENING)) as Hour
	hour_changed.emit(hour)


func set_hour(new_hour: Hour) -> void:
	if hour != new_hour:
		hour = new_hour
		hour_changed.emit(hour)


func is_dark() -> bool:
	return hour >= Hour.EVENING


## A lamp says where it is, so it can wait until nobody is looking there.
func enlist(id: String, at: Node3D) -> void:
	_places[id] = at
	_order.append(id)
	_order.sort_custom(func(a: String, b: String) -> bool: return a.md5_text() < b.md5_text())
	if not lamps.has(id):
		lamps[id] = false


func is_lit(id: String) -> bool:
	return lamps.get(id, false)


func turn_lamp(id: String, on: bool) -> void:
	if lamps.get(id, false) != on:
		lamps[id] = on
		lamp_turned.emit(id, on)


func lit_count() -> int:
	return lamps.values().count(true)


## Turns one lamp the way the hour wants it, if there is one out of sight.
func turn_one() -> String:
	for id: String in _order:
		if lamps[id] != is_dark() and is_instance_valid(_places[id]) and not is_watched(_places[id].global_position):
			turn_lamp(id, is_dark())
			return id
	return ""


func tell(what: StringName, about: Dictionary = {}) -> void:
	news.emit(what, about)


## Whether the player could see a point now.
func is_watched(point: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(point):
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, point, 1)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (hit.position as Vector3).distance_to(point) < 0.8


func player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func distance_to_player(node: Node3D) -> float:
	var who := player()
	return who.global_position.distance_to(node.global_position) if who != null else INF


## Calls `action` every so often while `at`, from the prop's origin, is out of sight.
func whenever_unseen(prop: Node3D, seconds: float, at: Vector3, action: Callable) -> Timer:
	var timer := Timer.new()
	timer.name = "Unseen"
	timer.wait_time = seconds
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		if not is_watched(prop.to_global(at)):
			action.call())
	prop.add_child(timer)
	return timer
