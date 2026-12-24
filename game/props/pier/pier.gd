class_name Pier
extends Node
## What the parts of Cloud Pier share: the player's tickets, the rider's card,
## and news that one part has for another. It lives in floors/amusement_park/floor.tscn.
##
## Rides and games are free. Games pay out tickets, and tickets buy prizes. Keep
## long-lived state in `memory`, which is saved. It is filled in after every
## prop's _ready, so wait for `restored` before relying on it.

## Something happened that other parts may care about, such as
## "ridden" {"id": "coaster"} or "played" {"id": "ring_toss", "won": 4}.
signal news(what: StringName, about: Dictionary)
signal restored
## The tickets or the rider's card changed.
signal changed

const GROUP := &"amusement_park"
## Everything with a box on the rider's card, by id, in the card's order.
const CARD: Dictionary[String, String] = {
	"carousel": "Grand Carousel",
	"wheel": "Skyline Wheel",
	"coaster": "The Nor'easter",
	"airships": "Captive Airships",
	"moon": "A Trip to the Moon",
	"bumpers": "Bumper Cars",
	"teacups": "Tea Party",
	"slide": "Lighthouse Slide",
	"fun_house": "Topsy-Turvy House",
	"striker": "High Striker",
}

var memory: Dictionary = {}
var is_restored := false


## The pier a node is part of, or null, such as in a test of one prop.
static func of(node: Node) -> Pier:
	return node.get_tree().get_first_node_in_group(GROUP) as Pier if node.is_inside_tree() else null


## Pays tickets for a game, if this is the pier. Says so on screen.
static func pay(from: Prop, id: String, count: int) -> void:
	var pier := of(from)
	if pier == null:
		return
	pier.award(count)
	pier.tell(&"played", {"id": id, "won": count})
	if count > 0:
		from.sound("pier_tickets", Vector3.UP, -4.0)
		Captions.say(from, "%d ticket%s. You have %d." % [count, "" if count == 1 else "s", pier.tickets()], 3.0)


## Punches a ride's box on the rider's card. Call it when a ride ends or is well under way.
static func punch(from: Node, id: String) -> void:
	var pier := of(from)
	if pier == null:
		return
	var first := not pier.has_ridden(id)
	var rides: Dictionary = pier.memory.get_or_add("rides", {})
	rides[id] = int(rides.get(id, 0)) + 1
	pier.tell(&"ridden", {"id": id, "first": first})
	pier.changed.emit()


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


func tickets() -> int:
	return int(memory.get("tickets", 0))


func award(count: int) -> void:
	memory["tickets"] = maxi(tickets() + count, 0)
	changed.emit()


## Takes tickets for a prize. False, and takes none, if there are too few.
func spend(count: int) -> bool:
	if tickets() < count:
		return false
	award(-count)
	return true


func has_ridden(id: String) -> bool:
	return times_ridden(id) > 0


func times_ridden(id: String) -> int:
	return int((memory.get("rides", {}) as Dictionary).get(id, 0))


## True if the player could see a change at this point. Use it to let things
## happen only behind their back.
func is_watched(point: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(point):
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, point, 1)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (hit.position as Vector3).distance_to(point) < 0.8
