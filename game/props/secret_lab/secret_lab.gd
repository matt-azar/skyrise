class_name SecretLab
extends Node
## What the parts of the secret lab share: the visitor's clearance card, long-lived
## state, and news that one area has for another. It lives in floors/secret_lab/floor.tscn.
##
## Doing an area's main thing stamps the card once. Keep long-lived state in `memory`,
## which is saved. It is filled in after every prop's _ready, so wait for `restored`
## before relying on it.

## Something happened that other parts may care about, such as "door" {"open": true}.
signal news(what: StringName, about: Dictionary)
signal restored
## The card got a new stamp.
signal stamped(id: String)

const GROUP := &"secret_lab"
## Every stamp on the card, in order, with what the staff's report says of it.
const STAMPS: Dictionary[String, String] = {
	"weights": "Weighed something. Wrote the number down.",
	"field": "Switched on the field. Watched what rose.",
	"flight": "Took the Article out. Brought it back.",
	"spin": "Rode the centrifuge. Rode it again.",
	"signal": "Answered the signal.",
	"life": "Fed Specimen 9. It seemed glad.",
	"film": "Watched the film to the end.",
	"interview": "Sat for the interview. Declined to name itself.",
}

var memory: Dictionary = {}
var is_restored := false


## The lab a node is part of, or null, such as in a test of one prop.
static func of(node: Node) -> SecretLab:
	return node.get_tree().get_first_node_in_group(GROUP) as SecretLab if node.is_inside_tree() else null


## Stamps the visitor's card. Call it when the player has done the thing.
static func stamp(from: Node, id: String) -> void:
	var lab := of(from)
	if lab == null or lab.has_stamp(id):
		return
	assert(STAMPS.has(id), "the card has no place for " + id)
	(lab.memory.get_or_add("stamps", []) as Array).append(id)
	lab.stamped.emit(id)
	Captions.say(from, "Your clearance card is stamped. %d of %d." % [lab.stamps().size(), STAMPS.size()], 3.0)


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


func tell(what: StringName, about: Dictionary = {}) -> void:
	news.emit(what, about)


## The stamps so far, in the order the player got them.
func stamps() -> Array:
	return memory.get("stamps", [])


func has_stamp(id: String) -> bool:
	return id in stamps()


func is_cleared() -> bool:
	return stamps().size() >= STAMPS.size()


## True if the player could see a change at this point.
func is_watched(point: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(point):
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, point, 1)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (hit.position as Vector3).distance_to(point) < 0.8


## Calls `action` once, as soon as nobody could see `at`, a point from the prop, and
## the player is at least `away` meters from it.
func when_unseen(prop: Node3D, at: Vector3, action: Callable, away := 0.0) -> void:
	while is_instance_valid(prop) and prop.is_inside_tree():
		var point := prop.to_global(at)
		var camera := get_viewport().get_camera_3d()
		if camera != null and camera.global_position.distance_to(point) >= away and not is_watched(point):
			action.call()
			return
		await get_tree().create_timer(0.3, false).timeout
