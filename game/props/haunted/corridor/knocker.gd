class_name HauntedKnocker
extends HauntedProp
## A brass number and a knocker on the nearest door. Knock, and somebody knocks
## back from the other side. They always knock once more than you did.

const PATIENCE := 1.6 ## Seconds without a knock before the answer.

@export var number := 1

var knocks := 0

var _door: Door
var _ring: Node3D
var _wait := 0.0


func _ready() -> void:
	set_process(false)
	FloorManager.when_complete(_fix)


func knock() -> void:
	if knocks < 5:
		knocks += 1
	_wait = PATIENCE
	set_process(true)
	sound("hotel_knock", Vector3(0, 1.4, 0.1), -4.0, 0.9)
	var tween := create_tween()
	tween.tween_property(_ring, "rotation:x", -0.7, 0.07)
	tween.tween_property(_ring, "rotation:x", 0.0, 0.05)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	set_process(false)
	var count := knocks + 1
	knocks = 0
	if _door == null or _door.is_open:
		return
	var house := HauntedHouse.of(self)
	if house != null and house.is_at_peace():
		Captions.say(self, "\"Come in, dear.\"")
		return
	var inside := _door.to_local(house.player().global_position).z < 0.0 if house != null and house.player() != null else false
	for i: int in count:
		# From the ceiling, in the room where that is the floor.
		sound("hotel_knock_back", Vector3(0, 2.9 if number == 2 else 1.3, 0.8 if inside else -0.8), -5.0, 0.72 + number * 0.04)
		await get_tree().create_timer(0.42 if i < count - 2 else 0.75, false).timeout


## Doors have no names of their own, so take the one this stands beside.
func _fix() -> void:
	for node: Node in get_parent().get_parent().find_children("*", "Door", true, false):
		var door := node as Door
		if (door.global_position - global_position).length() < 0.6:
			_door = door
	if _door == null:
		return
	var leaf := _door.get_child(0) as Node3D
	var face := Door.THICKNESS / 2.0
	var plate := pivot(Vector3(_door.width / 2.0, 1.45, face), leaf)
	lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.036, 0.006), Vector2(0.02, 0.014), Vector2(0, 0.02)], Vector3.ZERO, "haunted_brass", plate).rotation.x = PI / 2.0
	_ring = pivot(Vector3(0, 0.0, 0.022), plate)
	var path: Array[Vector3] = []
	for i: int in 15:
		var angle := TAU * i / 14.0
		path.append(Vector3(sin(angle) * 0.042, -0.042 + cos(angle) * 0.042, 0))
	tube(path, 0.006, "haunted_brass", _ring)
	ball(0.011, Vector3(0, -0.084, 0), "haunted_brass", _ring)
	rounded(Vector3(0.09, 0.11, 0.008), 0.003, Vector3(0, 0.17, 0.004), "haunted_brass", plate)
	words(str(number), 0.085, Vector3(0, 0.17, 0.0095), Color("#1a120a"), "serif_bold", plate)
	handle("Knock", Vector3(0.13, 0.17, 0.07), Vector3(0, -0.03, 0.035), func(_player: Player) -> void: knock(), plate)
	Blocks.light_from_probes(plate)
