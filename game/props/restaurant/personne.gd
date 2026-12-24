class_name Personne
extends Node
## What the rooms of the restaurant share: the seven courses of the evening, what has
## been served, and news that one room has for another. It lives in
## floors/restaurant/floor.tscn.
##
## Personne is French for "nobody". Nobody has a table here every night. Keep long-lived
## state in `memory`, which is saved. It is filled in after every prop's _ready, so wait
## for `restored` before relying on it.

## Something happened that other rooms may care about, such as "bell" {"at": "pass"}.
signal news(what: StringName, about: Dictionary)
signal restored
## A course was eaten at a table, by the player or by nobody.
signal served(course: String, quality: float)

const GROUP := &"restaurant"
const FLOOR := "res://data/floors/restaurant.json"
## The tasting menu, in order: the course, its name, and the room it is made in.
const COURSES: Dictionary[String, Array] = {
	"oysters": ["Oysters on ice", "larder"],
	"consomme": ["Consommé, very clear", "kitchen"],
	"sole": ["Sole meunière", "kitchen"],
	"sorbet": ["Sorbet in carved ice", "larder"],
	"duck": ["Pressed duck", "carts"],
	"cheese": ["The cheese trolley", "carts"],
	"souffle": ["Soufflé", "pastry"],
}

var memory: Dictionary = {}
var is_restored := false

var _rooms: Array = []


## The floor a node is part of, or null, such as in a test of one prop.
static func of(node: Node) -> Personne:
	return node.get_tree().get_first_node_in_group(GROUP) as Personne if node.is_inside_tree() else null


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	add_to_group(FloorManager.PERSIST)
	_rooms = Building.read_json(FLOOR).rooms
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


func tell(what: StringName, about: Dictionary = {}) -> void:
	news.emit(what, about)


## Counts a course that was eaten. `quality` runs from 0 to 1, and the best is kept.
func serve(course: String, quality: float) -> void:
	if not COURSES.has(course):
		push_error("The menu has no course " + course)
		return
	var all: Dictionary = memory.get_or_add("served", {})
	var first := not all.has(course)
	var before := count_served()
	all[course] = maxf(float(all.get(course, 0.0)), clampf(quality, 0.0, 1.0))
	Facts.put("restaurant_courses", count_served())
	if first:
		Captions.say(self, "%s. %d of %d." % [COURSES[course][0], count_served(), COURSES.size()], 4.0)
	served.emit(course, quality)
	if count_served() == COURSES.size() and before < COURSES.size():
		tell(&"star") # The whole menu has been served: the Guide sends the third star.


func has_served(course: String) -> bool:
	return (memory.get("served", {}) as Dictionary).has(course)


func count_served() -> int:
	return (memory.get("served", {}) as Dictionary).size()


func has_star() -> bool:
	return count_served() == COURSES.size()


## The id of the room the player is in, from data/floors/restaurant.json, or "".
func player_place() -> String:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return ""
	var at := (get_parent() as Node3D).to_local(player.global_position)
	for room: Dictionary in _rooms:
		if Rect2(room.rect[0], room.rect[1], room.rect[2] - room.rect[0], room.rect[3] - room.rect[1]).has_point(Vector2(at.x, at.z)):
			return room.id
	return ""


## True if the player could see a change at this point.
func is_watched(point: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(point):
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, point, 1)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (hit.position as Vector3).distance_to(point) < 0.8


## Calls `action` once, as soon as nobody could see `at`, a point from the prop.
func when_unseen(prop: Node3D, at: Vector3, action: Callable) -> void:
	while is_instance_valid(prop) and prop.is_inside_tree():
		if not is_watched(prop.to_global(at)):
			action.call()
			return
		await get_tree().create_timer(0.3, false).timeout
