class_name Hotel
extends Node
## What the parts of the hotel share: which rooms are locked, who is staying,
## and news that one part has for another. It lives in floors/hotel/floor.tscn.
##
## Keep long-lived state in `memory`, which is saved. It is filled in after every
## prop's _ready, so wait for `restored` before relying on it.

## Something happened that other parts may care about, such as
## "ordered" {"room": "2404", "dish": "soup"} or "bell" {}.
signal news(what: StringName, about: Dictionary)
signal restored
signal lock_changed(room: String)

const PATH := "res://data/hotel.json"
const GROUP := &"hotel"

static var _data: Dictionary = {}

var memory: Dictionary = {}
var is_restored := false

var _rooms: Array = []
var _grounds := PackedFloat32Array() ## The height of each room's floor. Many props ask every moment.


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(PATH)
	return _data


## The hotel a node is part of, or null, such as in a test of one prop.
static func of(node: Node) -> Hotel:
	return node.get_tree().get_first_node_in_group(GROUP) as Hotel if node.is_inside_tree() else null


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	add_to_group(FloorManager.PERSIST)
	_rooms = Building.read_json("res://data/floors/hotel.json").rooms
	for candidate: Dictionary in _rooms:
		_grounds.append(Building.lift("hotel", candidate.get("storey", 0)))
	_add_locks()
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
	for room: String in data().rooms:
		lock_changed.emit(room)


func tell(what: StringName, about: Dictionary = {}) -> void:
	news.emit(what, about)


# --- Rooms and guests


## The facts about a guest room from data/hotel.json, or an empty dictionary.
static func room(number: String) -> Dictionary:
	return data().rooms.get(number, {})


## The id in data/floors/hotel.json of the room around a point, such as "bar" or
## "room_2404". Empty in the elevator.
func place_of(point: Vector3) -> String:
	var local := (get_parent() as Node3D).to_local(point)
	var found := ""
	var highest := -INF
	for i: int in _rooms.size():
		var candidate: Dictionary = _rooms[i]
		var rect: Array = candidate.rect
		var ground := _grounds[i]
		if local.x >= rect[0] and local.x <= rect[2] and local.z >= rect[1] and local.z <= rect[3] \
				and ground < local.y + 0.5 and ground > highest:
			highest = ground
			found = candidate.id
	return found


func player_place() -> String:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	return place_of(player.global_position + Vector3.UP * 0.2) if player != null else ""


## True if the player could see a change at this point. Use it to let things
## happen only behind their back.
func is_watched(point: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(point):
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, point, 1)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (hit.position as Vector3).distance_to(point) < 0.8


# --- Keys and locks


func is_locked(number: String) -> bool:
	return room(number).get("locked", false) and not (memory.get("unlocked", []) as Array).has(number)


func unlock(number: String) -> void:
	if is_locked(number):
		(memory.get_or_add("unlocked", []) as Array).append(number)
		lock_changed.emit(number)


## A room key to carry. Its id is "room_key:2404". "room_key:master" opens all.
static func make_key(number: String) -> Held:
	var key := Held.new(StringName("room_key:" + number), "Master key" if number == "master" else "Key to " + number, Vector3(0.07, 0.02, 0.15))
	Blocks.add_mesh(key, "Tag", Blocks.rounded_mesh(Vector3(0.05, 0.012, 0.085), 0.005, "hotel_velvet_red" if number != "master" else "hotel_velvet_green"), Vector3(0, 0.008, 0.03))
	Blocks.add_mesh(key, "Shaft", Blocks.box_mesh(Vector3(0.007, 0.007, 0.07), "hotel_gold"), Vector3(0, 0.008, -0.045))
	Blocks.add_mesh(key, "Bit", Blocks.box_mesh(Vector3(0.022, 0.005, 0.014), "hotel_gold"), Vector3(0.012, 0.008, -0.07))
	var label := Label3D.new()
	label.text = "ALL" if number == "master" else number
	label.font = Lettering.font("deco")
	label.font_size = 48
	label.pixel_size = 0.0005
	label.outline_size = 0
	label.modulate = Color(0.9, 0.78, 0.5)
	label.position = Vector3(0, 0.0152, 0.03)
	label.rotation.x = -PI / 2.0
	key.add_child(label)
	key.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.25, 0)), Vector3(0.2, -0.2, -0.42))
	return key


func _add_locks() -> void:
	for number: String in data().rooms:
		var facts := room(number)
		if not facts.has("door"):
			continue
		var door := get_parent().get_node_or_null(NodePath("Generated/Walls/" + String(facts.door))) as Door
		if door == null:
			push_error("No door for room %s at %s" % [number, facts.door])
			continue
		if facts.get("locked", false):
			door.add_child(Lock.new(self, number, door))


## Covers a locked door's handle until the right key is used on it.
class Lock extends Interactable:
	var _hotel: Hotel
	var _number: String

	func _init(hotel: Hotel, number: String, door: Door) -> void:
		super()
		name = "Lock"
		_hotel = hotel
		_number = number
		prompt = "Unlock room " + number
		Blocks.add_shape(self, "Shape", Vector3(door.width, door.height, 0.12), Vector3.UP * door.height / 2.0)
		used.connect(_on_used)
		hotel.lock_changed.connect(func(room: String) -> void:
			if room == _number:
				_show())

	func _ready() -> void:
		_show()

	func _show() -> void:
		enabled = _hotel.is_locked(_number)
		collision_layer = LAYER if enabled else 0

	func _on_used(_player: Player) -> void:
		if Hands.has(self, "room_key:" + _number) or Hands.has(self, "room_key:master"):
			Sounds.play(self, "hotel_unlock", Vector3(0, 1, 0), -6.0)
			_hotel.unlock(_number)
			return
		Sounds.play(self, "hotel_locked", Vector3(0, 1, 0), -8.0)
		var held := Hands.carried(self)
		if held != null and String(held.id).begins_with("room_key:"):
			Captions.say(self, "This is the key to %s." % String(held.id).get_slice(":", 1))
		else:
			Captions.say(self, "Locked. The keys are at the front desk.")
