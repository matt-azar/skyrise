class_name Hospital
extends Node
## What the parts of Hale Memorial share: the visitor's chart, the patients, the
## clocks, calls over the loudspeakers, and news one part has for another. It lives
## in floors/hospital/floor.tscn, and docs/hospital.md explains how it is used.

## Something happened that other areas may care about, such as "filled" {"medicine": "iron"}.
signal news(what: StringName, about: Dictionary)
## A line was written on the visitor's chart.
signal charted(test: String)
## `memory` holds what was saved. Always comes once after the floor is loaded.
signal restored

const GROUP := &"hospital"
const LISTENED := &"hospital_listened" # What a stethoscope can hear. See `listen_to`.
const PATIENTS := "res://data/hospital/patients.json"
const FLOOR := "res://data/floors/hospital.json"
const FIRST_MINUTE := 4 * 60 # It is always the hour after four in the morning.

## Anything the areas want to keep, by keys that start with the area's name.
var memory: Dictionary = {}
var is_restored := false

## Test id to {"result": "20/20", "at": "4:12"}, in the order they were done.
var _chart: Dictionary = {}
var _remarks: Array = []
var _seconds := 0.0

static var _data: Dictionary = {}


## The hospital a node is part of, or null, such as in a test of one prop.
static func of(node: Node) -> Hospital:
	return node.get_tree().get_first_node_in_group(GROUP) as Hospital if node.is_inside_tree() else null


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(PATIENTS)
	return _data


## {"bed", "name", "work", "age", "complaint", "medicine", "film", "blood", "diet"}.
static func patient(id: String) -> Dictionary:
	return data().patients.get(id, {})


## The id of whoever has this bed on the ward, 1 to 10.
static func in_bed(number: int) -> String:
	for id: String in data().patients:
		if int(data().patients[id].bed) == number:
			return id
	return ""


## {"name", "form", "color", "directions", "parts"}.
static func medicine(id: String) -> Dictionary:
	return data().medicines.get(id, {})


## Lets the stethoscope hear something: a wall, a clock, a teddy bear. `loop` names a
## sound in art/sounds, and `words` is what the player is told, both optional.
static func listen_to(node: Node3D, loop_sound: String, words := "") -> void:
	node.add_to_group(LISTENED)
	node.set_meta(&"heard", loop_sound)
	node.set_meta(&"heard_words", words)


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	add_to_group(FloorManager.PERSIST)
	FloorManager.when_complete(func() -> void:
		if not is_restored: # Nothing was saved yet.
			is_restored = true
			restored.emit())


func _process(delta: float) -> void:
	_seconds += delta


func capture() -> Variant:
	return {"memory": memory, "chart": _chart, "remarks": _remarks, "seconds": _seconds}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	memory = (saved.get("memory", {}) as Dictionary).duplicate(true)
	_chart = (saved.get("chart", {}) as Dictionary).duplicate(true)
	_remarks = (saved.get("remarks", []) as Array).duplicate(true)
	_seconds = float(saved.get("seconds", 0.0))
	is_restored = true
	restored.emit()


func tell(what: StringName, about: Dictionary = {}) -> void:
	news.emit(what, about)


## Minutes since midnight. After 4:59 it is four o'clock again.
func minutes() -> float:
	return FIRST_MINUTE + fmod(_seconds / 60.0, 60.0)


func clock_time() -> String:
	return "%d:%02d" % [int(minutes()) / 60, int(minutes()) % 60]


## Writes a result on the visitor's chart. `test` is an id under "tests" in the data.
func record(test: String, result: String) -> void:
	_chart.erase(test)
	_chart[test] = {"result": result, "at": clock_time()}
	Facts.put("hospital_chart", _chart.size())
	charted.emit(test)


## Adds a line under "Remarks" on the chart, once.
func remark(line: String) -> void:
	for known: Array in _remarks:
		if known[1] == line:
			return
	_remarks.append([clock_time(), line])
	charted.emit("")


## A test's result, or "".
func result(test: String) -> String:
	return String((_chart.get(test, {}) as Dictionary).get("result", ""))


func chart() -> Dictionary:
	return _chart


## [[time, line], ...]
func remarks() -> Array:
	return _remarks


## How many of the ten tests are done.
func tests_done() -> int:
	return _chart.size()


## A new visitor: an empty chart. What the areas keep in `memory` stays.
func clear_chart() -> void:
	_chart.clear()
	_remarks.clear()
	charted.emit("")


## Calls something over the loudspeakers. `line` is a voice line, "hospital_night/page_farrow".
func page(line: String) -> void:
	tell(&"page", {"line": line})


## Calls `action` once, as soon as nobody could see `at`, a point from the prop.
func when_unseen(prop: Node3D, at: Vector3, action: Callable, no_nearer := 0.0) -> void:
	while is_instance_valid(prop) and prop.is_inside_tree():
		if not is_watched(prop.to_global(at)) and _distance(prop.to_global(at)) >= no_nearer:
			action.call()
			return
		await get_tree().create_timer(0.3, false).timeout


## True if the player could see a change at this point, through windows too.
func is_watched(point: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(point):
		return false
	var from := camera.global_position
	for pane: int in 3:
		var hit := camera.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, point, 1))
		if hit.is_empty() or (hit.position as Vector3).distance_to(point) < 0.8:
			return true
		if not _is_glass(hit):
			return false
		from = (hit.position as Vector3) + (point - from).normalized() * 0.06
	return false


## The id in data/floors/hospital.json of the room the player is in, or "".
func player_place() -> String:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return ""
	var at := (get_parent() as Node3D).to_local(player.global_position)
	for room: Dictionary in Building.read_json(FLOOR).rooms:
		if Rect2(room.rect[0], room.rect[1], room.rect[2] - room.rect[0], room.rect[3] - room.rect[1]).has_point(Vector2(at.x, at.z)):
			return room.id
	return ""


func _is_glass(hit: Dictionary) -> bool:
	var body := hit.collider as CollisionObject3D
	var shape := body.shape_owner_get_owner(body.shape_find_owner(hit.shape)) as Node if body != null else null
	return shape != null and String(shape.name).ends_with("GlassShape")


func _distance(from: Vector3) -> float:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	return player.global_position.distance_to(from) if player != null else INF
