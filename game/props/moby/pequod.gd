class_name Pequod
extends Node
## What the parts of the Moby Dick floor share: the ship's log, long-lived state,
## and news that one area has for another. It lives in floors/moby_dick/floor.tscn.
##
## Nothing here is scored. What the player does is entered in the log once, and
## the log lies open in the captain's cabin. Keep long-lived state in `memory`,
## which is saved. It is filled in after every prop's _ready, so wait for
## `restored` before relying on it.

## Something happened that other parts may care about, such as
## "rang" {"bell": "ship"} or "logged" {"id": "chase"}.
signal news(what: StringName, about: Dictionary)
signal restored
## An entry was made in the log.
signal changed

const GROUP := &"moby_dick"
const WHALE := "chase" ## The one entry that gets a white whale beside it.
## Everything the log has a line for, by id, in the log's order.
const LOG: Dictionary[String, String] = {
	"articles": "Signed the ship's articles.",
	"chowder": "Dined at the Try Pots, clam and cod.",
	"sermon": "Heard Father Mapple preach.",
	"bed": "Slept at the Spouter-Inn. Woke with company.",
	"gam": "Took letters aboard for ships that may not come.",
	"capstan": "All hands to the capstan. Anchor's up.",
	"helm": "Took a trick at the helm.",
	"lookout": "Two hours at the masthead. There she blows.",
	"sails": "Made sail.",
	"scrimshaw": "Fine weather. Worked at scrimshaw.",
	"cetology": "Put the whales in order. The order did not hold.",
	"try_works": "Tried out, stowed down and cleared up.",
	"candles": "Made spermaceti candles.",
	"leak": "Oil in the hold is leaking. Found the cask.",
	"harpoon": "Forged a harpoon.",
	"coffin": "Caulked a coffin for a life-buoy.",
	"chart": "Pricked the chart. He will be on the Line.",
	"doubloon": "Looked at the doubloon. It looked back.",
	"bower": "Measured a whale's skeleton with a green stick.",
	"deep": "Went below the keel.",
	"chase": "Lowered for the white whale.",
}

var memory: Dictionary = {}
var is_restored := false


## The ship a node is part of, or null, such as in a test of one prop.
static func of(node: Node) -> Pequod:
	return node.get_tree().get_first_node_in_group(GROUP) as Pequod if node.is_inside_tree() else null


## Enters something in the log. Call it when the player has done it. Only the
## first time makes an entry.
static func enter(from: Node, id: String) -> void:
	var ship := of(from)
	if ship == null or ship.has_logged(id):
		return
	assert(LOG.has(id), "the log has no line for " + id)
	(ship.memory.get_or_add("log", []) as Array).append(id)
	ship.tell(&"logged", {"id": id})
	ship.changed.emit()
	Captions.say(from, "Entered in the ship's log.", 2.5)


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


## The entries made so far, in the order the player made them.
func entries() -> Array:
	return memory.get("log", [])


func has_logged(id: String) -> bool:
	return id in entries()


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
