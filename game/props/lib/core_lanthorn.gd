class_name Lanthorn
extends Node
## What the parts of the grand library share: the reader's ticket, long-lived
## state, and news that one area has for another. It lives in
## floors/grand_library/floor.tscn. The plan is in docs/grand_library.md.
##
## Keep long-lived state in `memory`, which is saved. It is filled in after every
## prop's _ready, so wait for `restored` before relying on it.

## Something happened that other parts may care about, such as "slip" {"id": "emma"}.
signal news(what: StringName, about: Dictionary)
signal restored
## The ticket has a new stamp.
signal changed

const GROUP := &"grand_library"
## What the ticket has a space for, in its order, and the words beside the stamp.
const TICKET: Dictionary[String, String] = {
	"ticket": "Admitted as a reader",
	"catalog": "Found a book by its card",
	"reading": "Read a book through",
	"borrowed": "Borrowed and brought back",
	"ladder": "Went up for a high one",
	"night": "Sat beside the night reader",
	"slip": "Had a book sent up",
	"shelving": "Put a cart of books away",
	"presses": "Moved the presses",
	"story": "Stayed for the story",
	"popup": "Stood inside a book",
	"printed": "Pulled a page off the press",
	"bound": "Wrote one of our books",
	"listened": "Heard an old voice",
	"posters": "Answered the call for books",
	"map": "Watched the city grow",
	"stereo": "Saw it in the round",
	"gilded": "Laid a leaf of gold",
	"scraped": "Read what was rubbed out",
	"passage": "Went between the walls",
	"overdue": "Found the overdue book",
}

var memory: Dictionary = {}
var is_restored := false


## The library a node is part of, or null, such as in a test of one prop.
static func of(node: Node) -> Lanthorn:
	return node.get_tree().get_first_node_in_group(GROUP) as Lanthorn if node.is_inside_tree() else null


## Stamps the ticket for something the player has done. Only the first time counts.
static func stamp(from: Node, id: String) -> void:
	var library := of(from)
	if library == null or library.has_stamp(id):
		return
	assert(TICKET.has(id), "the ticket has no space for " + id)
	(library.memory.get_or_add("stamps", []) as Array).append(id)
	library.tell(&"stamped", {"id": id})
	library.changed.emit()
	Captions.say(from, "Stamped on your ticket: %s." % TICKET[id].to_lower(), 2.5)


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


func stamps() -> Array:
	return memory.get("stamps", [])


func has_stamp(id: String) -> bool:
	return id in stamps()


## True if the player could see a change at this point.
func is_watched(point: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(point):
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, point, 1)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (hit.position as Vector3).distance_to(point) < 0.8


## True if the player could see any of these points.
func is_any_watched(points: Array[Vector3]) -> bool:
	return points.any(is_watched)
