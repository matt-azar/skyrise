class_name HauntedHouse
extends Node
## What the parts of the Merrow House share: its seven spirits, news that one
## part has for another, and whether anybody is watching. It lives in
## floors/haunted_house/floor.tscn.
##
## Keep long-lived state in `memory`, which is saved. It is filled in after every
## prop's _ready, so wait for `restored` before relying on it.
##
## Nothing here can harm the player, and nothing has to be done.

## Something happened that other parts may care about, such as
## "rested" {"spirit": "pip"}, "knock" {"at": Vector3} or "wake" {}.
signal news(what: StringName, about: Dictionary)
signal restored

const PATH := "res://data/haunted.json"
const FLOOR := "res://data/floors/haunted_house.json"
const GROUP := &"haunted_house"
const FLAMES := &"haunted_flames"

static var _data: Dictionary = {}

var memory: Dictionary = {}
var is_restored := false

var _rooms: Array = []


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(PATH)
	return _data


## The house a node is part of, or null, such as in a test of one prop.
static func of(node: Node) -> HauntedHouse:
	return node.get_tree().get_first_node_in_group(GROUP) as HauntedHouse if node.is_inside_tree() else null


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	add_to_group(FloorManager.PERSIST)
	_rooms = Building.read_json(FLOOR).rooms
	for door: Node in get_parent().find_children("*", "Door", true, false):
		_panel(door as Door)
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


# --- The spirits


## The facts about a spirit from data/haunted.json.
static func spirit(id: String) -> Dictionary:
	return data().spirits.get(id, {})


func is_rested(id: String) -> bool:
	return id in (memory.get("rested", []) as Array)


func rested_count() -> int:
	return (memory.get("rested", []) as Array).size()


## A spirit has what it wanted. Its candle in the hall lights by itself.
func rest(id: String) -> void:
	if is_rested(id) or spirit(id).is_empty():
		return
	(memory.get_or_add("rested", []) as Array).append(id)
	Facts.announce(&"device_used", "haunted_rested_" + id)
	tell(&"rested", {"spirit": id})


## True once all seven are at rest and have had their wake. The house is kind then.
func is_at_peace() -> bool:
	return memory.get("wake", false)


# --- How frightening the house is


## False when the visitors' book in the hall asks for a quiet night. Sudden
## things ask this first. Slow and distant ones need not.
func is_restless() -> bool:
	return not memory.get("quiet", false) and not is_at_peace()


## Makes the flames near a point dip, as if somebody walked past.
func gutter(at: Vector3, reach := 6.0, seconds := 1.4) -> void:
	for flame: Node in get_tree().get_nodes_in_group(FLAMES):
		if (flame as Node3D).global_position.distance_to(at) < reach:
			(flame as HauntedFlame).gutter(seconds)


# --- Who is where


## The id in data/floors/haunted_house.json of the room around a point, such as
## "parlor". Empty in the elevator.
func place_of(point: Vector3) -> String:
	var local := (get_parent() as Node3D).to_local(point)
	var found := ""
	var highest := -INF
	for candidate: Dictionary in _rooms:
		var rect: Array = candidate.rect
		var ground := Building.lift("haunted_house", candidate.get("storey", 0))
		if local.x >= rect[0] and local.x <= rect[2] and local.z >= rect[1] and local.z <= rect[3] \
				and ground < local.y + 0.5 and ground > highest:
			highest = ground
			found = candidate.id
	return found


func player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func player_place() -> String:
	return place_of(player().global_position + Vector3.UP * 0.2) if player() != null else ""


## Meters from the player to a point.
func distance(point: Vector3) -> float:
	return player().global_position.distance_to(point) if player() != null else INF


## True if the player could see a change at this point.
func is_watched(point: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(point):
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, point, 1)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (hit.position as Vector3).distance_to(point) < 0.8


## Asks every few seconds, and calls `action` when nobody could see `at`, a
## point from the prop's origin. Ends with the prop.
static func behind_back(prop: Node3D, seconds: float, at: Vector3, action: Callable) -> Timer:
	var timer := Timer.new()
	timer.name = "BehindBack"
	timer.wait_time = seconds
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		var house := of(prop)
		if house != null and not house.is_watched(prop.to_global(at)):
			action.call())
	prop.add_child(timer)
	return timer


## Makes a plain door into a dark six-paneled one with a brass knob.
static func _panel(door: Door) -> void:
	var leaf := door.get_child(0) as Node3D # The part that swings.
	var dark := Blocks.material("haunted_wood")
	for mesh: Node in leaf.find_children("*", "MeshInstance3D", true, false):
		if String(mesh.name).begins_with("Leaf"):
			(mesh as MeshInstance3D).material_override = dark
		else:
			(mesh as MeshInstance3D).visible = false # The office's lever handles.
	var wide := (door.width - 0.36) / 2.0
	for side: float in [-1.0, 1.0]:
		var out := side * (Door.THICKNESS / 2.0 + 0.004)
		for column: int in 2:
			var x := 0.12 + wide / 2.0 + column * (wide + 0.12)
			for row: Array in [[0.18, 0.62], [0.94, 0.62], [1.7, door.height - 1.85]]:
				var size := Vector2(wide, row[1])
				var middle := Vector3(x, float(row[0]) + size.y / 2.0, out)
				Blocks.add_mesh(leaf, "Panel", Blocks.box_mesh(Vector3(size.x, size.y, 0.008), "haunted_wood"), middle)
				Blocks.add_mesh(leaf, "Field", Blocks.box_mesh(Vector3(size.x - 0.07, size.y - 0.07, 0.016), "haunted_wood"), middle)
		var knob := HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.028, 0), Vector2(0.028, 0.004), Vector2(0.01, 0.008), Vector2(0.01, 0.026), Vector2(0.026, 0.036), Vector2(0.03, 0.05), Vector2(0.022, 0.062), Vector2(0, 0.066)]), Blocks.material("haunted_brass"))
		var made := Blocks.add_mesh(leaf, "Knob", knob, Vector3(door.width - 0.07, 0.86, side * Door.THICKNESS / 2.0))
		made.rotation.x = side * PI / 2.0
	Blocks.light_from_probes(leaf)
