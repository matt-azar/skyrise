class_name ShaftSight
extends Prop
## Leaves undrawn what can't be seen on the other storeys of a floor built round an open shaft.
## Another storey is only seen through the shaft, past the edge of its ceiling or its floor, so
## a thing there is hidden once it stands too far back for how high the eye is. Everything on
## the eye's own storey is drawn. Hidden things still run, sound and keep their state, and the
## rooms' reflections still show them.

const CAMERAS := LampLight.CAMERAS ## The layers a camera sees. Reflections have their own.
const KEPT := 1 << 30 # A thing on no layer at all while a lamp shines on it can crash Godot.
const AT_ONCE := 500 # Things looked at in one frame.
const MOVED := 0.35
const SLACK := 0.4 # For leaning out, and things that sway.

@export var shaft := Rect2(-7, 8, 14, 14)

var _things: Array[GeometryInstance3D] = []
var _layers := PackedInt32Array()
var _storeys := PackedInt32Array()
var _back := PackedFloat32Array() # How far behind the edge of the shaft.
var _low := PackedFloat32Array()
var _high := PackedFloat32Array()
var _floors := PackedFloat32Array() # By storey.
var _ceilings := PackedFloat32Array()
var _next := 0
var _eye := Vector3.INF
var _all := false


func _ready() -> void:
	set_process(false)
	add_to_group(CctvRecorder.SPARING)
	FloorManager.when_complete(_start)


func all_drawn(on: bool) -> void:
	_all = on
	look()


## Goes through everything at once, for a camera that has just been put somewhere.
func look() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	_eye = camera.global_position
	_next = 0
	while _next < _things.size():
		_look(_eye)


func _start() -> void:
	if not is_inside_tree():
		return
	var generated := get_parent().get_parent()
	var manager := FloorManager.containing(self)
	if manager == null:
		return
	var id: String = Building.stop_at(manager.level).floor
	var plan := Building.read_json("res://data/floors/%s.json" % id)
	for storey: int in Building.storeys(id).size():
		_floors.append(Building.lift(id, storey))
		_ceilings.append(_floors[storey])
	for room: Dictionary in plan.rooms:
		var storey := int(room.get("storey", 0))
		_ceilings[storey] = maxf(_ceilings[storey], _floors[storey] + float(room.get("height", plan.height)))
	var middle: Vector3 = (generated as Node3D).global_position
	for group: String in ["Props", "Walls", "Rooms"]:
		for node: Node in generated.get_node(group).find_children("*", "GeometryInstance3D", true, false):
			var thing := node as GeometryInstance3D
			if not _is_loose(thing):
				_add(thing, middle)
	set_process(true)


## What can be carried off isn't always where it began.
func _is_loose(thing: Node) -> bool:
	var node := thing
	while node != null and node != get_parent():
		if node is RigidBody3D or node.is_in_group(&"loose_things"):
			return true
		node = node.get_parent()
	return false


func _add(thing: GeometryInstance3D, middle: Vector3) -> void:
	var box := thing.global_transform * thing.get_aabb()
	box.position -= middle
	var from := Vector2(box.position.x, box.position.z)
	var to := Vector2(box.end.x, box.end.z)
	var back := maxf(maxf(shaft.position.x - to.x, from.x - shaft.end.x), maxf(shaft.position.y - to.y, from.y - shaft.end.y)) - SLACK
	if back <= 0.0 or thing.layers & CAMERAS == 0:
		return
	var storey := _storey_at(box.get_center().y)
	if box.position.y < _floors[storey] - 0.6 or box.end.y > _ceilings[storey] + 0.6:
		return # It belongs to more than one.
	_things.append(thing)
	_layers.append(thing.layers & CAMERAS)
	_storeys.append(storey)
	_back.append(back)
	_low.append(box.position.y - SLACK)
	_high.append(box.end.y + SLACK)


func _storey_at(height: float) -> int:
	for storey: int in range(_floors.size() - 1, 0, -1):
		if height >= _floors[storey] - 0.25:
			return storey
	return 0


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	if _next >= _things.size():
		if camera.global_position.distance_squared_to(_eye) < MOVED * MOVED:
			return
		_next = 0
		_eye = camera.global_position
	_look(_eye)


func _look(from: Vector3) -> void:
	var eye := from - (get_parent().get_parent() as Node3D).global_position
	var own := _storey_at(eye.y)
	var off := Vector2(eye.x, eye.z).clamp(shaft.position, shaft.end).distance_to(Vector2(eye.x, eye.z))
	var across := maxf(shaft.size.x, shaft.size.y) + off + SLACK
	var steepest_down := (eye.y - _floors[own] + SLACK) / maxf(off, 0.01)
	var steepest_up := (_ceilings[own] - eye.y + SLACK) / maxf(off, 0.01)
	var last := mini(_next + AT_ONCE, _things.size())
	for i: int in range(_next, last):
		if not is_instance_valid(_things[i]):
			continue
		var storey := _storeys[i]
		var seen := _all or storey == own or not from.is_finite()
		if not seen and storey < own: # Under the edge of its ceiling, and over the edge of the eye's floor.
			var drop := eye.y - _ceilings[storey]
			seen = drop <= (_ceilings[storey] - _low[i]) * across / _back[i] and drop / across <= steepest_down
		elif not seen:
			var climb := _floors[storey] - eye.y
			seen = climb <= (_high[i] - _floors[storey]) * across / _back[i] and climb / across <= steepest_up
		var layers := _things[i].layers
		if seen != (layers & CAMERAS != 0) and layers & LampLight.LIVE_LAYER == 0: # Those keep the lamps near them.
			_things[i].layers = layers | _layers[i] if seen else layers & ~CAMERAS | KEPT
	_next = last
