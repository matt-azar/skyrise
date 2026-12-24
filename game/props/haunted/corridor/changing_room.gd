class_name HauntedChangingRoom
extends Prop
## Room 3, which is a different room each time its door is shut and opened.
##
## The sets are small rooms built inside the real one. Those not in use are
## hidden and out of the physics, so they cost nothing. The origin is the doorway.

signal changed(id: String)

const GROUP := &"haunted_changing"
## In the order they come round. The first is the real room.
const ROUND: Array[String] = ["red", "office", "child", "lift", "cabin", "white"]
const ALL: Array[String] = ["office", "child", "lift", "cabin", "white", "end"]
const PIECES := "res://game/props/generated/haunted_corridor_rooms_%s.tscn"
## Loaded with the floor, in the background, so that arriving here doesn't stop
## the game while they are read. The others' scripts use this one,
## so they can't be here.
const EARLY: Array[PackedScene] = [
		preload("res://game/props/generated/haunted_corridor_rooms_child.tscn"),
		preload("res://game/props/generated/haunted_corridor_rooms_cabin.tscn")]

var now := "red"
var visits := 0

var _sets: Dictionary[String, Node3D] = {}
var _red: Array[Node3D] = []
var _door: Door
var _was_open := false


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	for id: String in ALL:
		var made := (load(PIECES % id) as PackedScene).instantiate() as Node3D
		made.name = id.to_pascal_case()
		add_child(made)
		Blocks.light_from_probes(made)
		_sets[id] = made
	FloorManager.when_complete(_gather)
	FloorManager.when_complete(_put)
	FloorManager.when_complete(_find_door)


func capture() -> Variant:
	return {"now": now if now != "end" else "red", "visits": visits}


func restore(state: Variant) -> void:
	visits = state.visits
	show_set(state.now)


func show_set(id: String) -> void:
	now = id
	_put()
	changed.emit(id)


func current() -> Node3D:
	return _sets.get(now)


## The next room round.
func change() -> void:
	visits += 1
	show_set(ROUND[(ROUND.find(now) + 1) % ROUND.size()])


func is_player_inside() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return false
	var at := to_local(player.global_position)
	return at.z < 0.1 and at.z > -7.6 and absf(at.x) < 5.4 and absf(at.y) < 2.0


func door() -> Door:
	return _door


func _process(_delta: float) -> void:
	if _door == null:
		return
	if _was_open and not _door.is_open and is_zero_approx((_door.get_child(0) as Node3D).rotation.y):
		_was_open = false
		if not is_player_inside():
			change()
	elif _door.is_open:
		_was_open = true


func _put() -> void:
	for id: String in _sets:
		_show(_sets[id], id == now)
	for node: Node3D in _red:
		_show(node, now == "red")


func _show(node: Node3D, there: bool) -> void:
	node.visible = there
	node.process_mode = Node.PROCESS_MODE_INHERIT if there else Node.PROCESS_MODE_DISABLED


## What stands in the real room.
func _gather() -> void:
	for node: Node in get_parent().get_children():
		if String(node.name).begins_with("CorridorRoomsRed"):
			_red.append(node as Node3D)


func _find_door() -> void:
	for node: Node in get_parent().get_parent().find_children("*", "Door", true, false):
		if (node as Node3D).global_position.distance_to(global_position) < 0.4:
			_door = node as Door
