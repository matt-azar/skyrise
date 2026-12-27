class_name Cathedral
extends Node
## What the parts of the cathedral share: the verger's round book, long-lived state,
## and news that one area has for another. It lives in floors/cathedral/floor.tscn.
##
## Nothing is scored. A duty the player has seen to is ticked in the round book, and
## one more candle burns on the great stand at the crossing. Keep long-lived state in
## `memory`, which is saved. It is filled in after every prop's _ready, so wait for
## `restored` before relying on it.

## Something happened that other parts may care about, such as "rang" {"bell": 3}.
signal news(what: StringName, about: Dictionary)
signal restored
## A duty was ticked in the round book.
signal changed

const GROUP := &"cathedral"
## The verger's duties by id, in the order of the book.
const ROUND: Dictionary[String, String] = {
	"organ": "Play the great organ.",
	"wind": "Give the organ wind.",
	"tune": "Tune the pipe that is out of tune.",
	"candle": "Light a candle.",
	"labyrinth": "Walk the labyrinth to the center.",
	"font": "Put the baptism cards in order.",
	"evensong": "Conduct the choir at evensong.",
	"altar": "Set out the high altar.",
	"pendulum": "Start the pendulum.",
	"clock": "Start the clock's procession.",
	"brass": "Take a rubbing of a brass.",
	"garden": "Water the cloister garden.",
	"incense": "Fill and swing the thurible.",
	"crypt": "Light a candle at each of the bishops' tombs.",
	"lamp": "Fill and light the sanctuary lamp in the crypt.",
	"spring": "Fill the font in the baptistery.",
	"echo": "Play the echo organ.",
	"bells": "Ring a touch on the bells.",
	"clockwork": "Wind the great clock.",
	"carillon": "Play the carillon.",
	"window": "Make a window.",
	"scribe": "Finish the scribe's page.",
	"handbells": "Ring the handbells in order.",
	"carving": "Carve a stone for the roof.",
}

## Things in rooms this deep, by the start of their names, are not drawn from farther away.
## Walls hide most of them, but the galleries and the organ loft are open to the nave.
const REACH: Dictionary[String, float] = {"Organ": 24.0, "School": 28.0, "Bells": 20.0, "Cloister": 24.0, "Crypt": 26.0, "Treasury": 26.0}

var memory: Dictionary = {}
var is_restored := false


## The cathedral a node is part of, or null, such as in a test of one prop.
static func of(node: Node) -> Cathedral:
	return node.get_tree().get_first_node_in_group(GROUP) as Cathedral if node.is_inside_tree() else null


## Ticks a duty in the round book, once the player has done it. Only the first time counts.
static func keep(from: Node, id: String) -> void:
	var here := of(from)
	if here == null or here.has_kept(id):
		return
	if not ROUND.has(id):
		push_error("The round book has no duty " + id)
		return
	(here.memory.get_or_add("kept", []) as Array).append(id)
	here.tell(&"kept", {"id": id})
	here.changed.emit()
	Captions.say(from, "Round book: %s  %d of %d done." % [ROUND[id], here.kept().size(), ROUND.size()], 4.0)


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	add_to_group(FloorManager.PERSIST)
	FloorManager.when_complete(_start)


func _start() -> void:
	_limit_reach()
	if not is_restored: # Nothing was saved yet.
		is_restored = true
		restored.emit()


func _limit_reach() -> void:
	for prop: Node in get_node(^"../Generated/Props").get_children():
		for start: String in REACH:
			if prop.name.begins_with(start):
				for part: Node in prop.find_children("*", "GeometryInstance3D", true, false):
					var drawn := part as GeometryInstance3D
					if is_zero_approx(drawn.visibility_range_end):
						drawn.visibility_range_end = REACH[start]


func capture() -> Variant:
	return memory


func restore(state: Variant) -> void:
	memory = (state as Dictionary).duplicate(true)
	is_restored = true
	restored.emit()
	changed.emit()


func tell(what: StringName, about: Dictionary = {}) -> void:
	news.emit(what, about)


## The duties done so far, in the order the player did them.
func kept() -> Array:
	return memory.get("kept", [])


func has_kept(id: String) -> bool:
	return id in kept()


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
