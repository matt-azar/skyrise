class_name InfernoB17Doors
extends Prop
## A wall's row of doors, all of one vice president. Behind them is the lead of the wall, but for one that has a room.

const THINGS := "res://art/models/inferno_b17/things.glb"
const HINGE := Vector3(-0.469, 0, 0.052)
const WIDE := 0.938
const TALL := 2.15
const OPEN := -100.0
const SECONDS := 0.8

@export var spots: Array = [] ## [x, z, yaw] of the middle of each doorway, on the face of the wall.
@export var ajar: Array = [] ## Which of them stand open, and how far, in degrees: [[index, degrees], ...].
@export var real := -1 ## The one with a room behind it.

var _hinges: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _open: Array[bool] = []
var _solids: Array[CollisionShape3D] = []
var _leaves: MultiMesh
var _moving: Dictionary[int, bool] = {}


func _ready() -> void:
	remember()
	set_process(false)
	var leaf := InfernoParts.of(THINGS)["leaf"]
	_leaves = MultiMesh.new()
	_leaves.transform_format = MultiMesh.TRANSFORM_3D
	_leaves.mesh = leaf
	_leaves.instance_count = spots.size()
	var room := AABB(Vector3(float(spots[0][0]), 0, float(spots[0][1])), Vector3(0, TALL, 0))
	for i: int in spots.size():
		var spot: Array = spots[i]
		var stand := pivot(Vector3(float(spot[0]), 0, float(spot[1])))
		stand.rotation_degrees.y = float(spot[2])
		room = room.expand(stand.position)
		var hinge := pivot(HINGE, stand)
		_hinges.append(hinge)
		_open.append(false)
		_handles.append(handle("Open the door", Vector3(WIDE, TALL, 0.09), Vector3(WIDE / 2.0, TALL / 2.0, 0.022), func(_who: Player) -> void: swing(i), hinge))
		var solid := CollisionShape3D.new()
		var form := BoxShape3D.new()
		form.size = Vector3(WIDE, TALL, 0.05)
		solid.shape = form
		add_child(solid)
		_solids.append(solid)
	if real >= 0: # Light comes through its glass.
		var own := part(leaf, Vector3.ZERO, _hinges[real])
		for s: int in leaf.get_surface_count():
			if leaf.surface_get_material(s).resource_name == "inferno_b17_door":
				own.set_surface_override_material(s, load("res://art/materials/inferno_b17_door_lit.tres") as Material)
	var node := MultiMeshInstance3D.new()
	node.multimesh = _leaves
	node.custom_aabb = room.grow(1.0)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	for pair: Array in ajar:
		_open[int(pair[0])] = true
		_hinges[int(pair[0])].rotation_degrees.y = -float(pair[1])
	for i: int in spots.size():
		_show(i)


func swing(i: int) -> void:
	_open[i] = not _open[i]
	sound("door_open" if _open[i] else "door_close", (_hinges[i].get_parent() as Node3D).position + Vector3.UP, -12.0, 0.92)
	_solids[i].disabled = true # It passes through the player instead of trapping them.
	_moving[i] = true
	set_process(true)
	var move := create_tween()
	move.tween_property(_hinges[i], ^"rotation_degrees:y", OPEN if _open[i] else 0.0, SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	move.tween_callback(func() -> void: _moving.erase(i))


func is_open(i: int) -> bool:
	return _open[i]


func _process(_delta: float) -> void:
	var waiting := false
	for i: int in spots.size():
		if _solids[i].disabled:
			_show(i)
			waiting = waiting or _solids[i].disabled
	set_process(waiting)


## Draws a leaf where its hinge has it. It becomes solid once it rests and nobody stands in it.
func _show(i: int) -> void:
	var hinge := (_hinges[i].get_parent() as Node3D).transform * _hinges[i].transform
	_leaves.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -0.5, 0)) if i == real else hinge)
	_solids[i].transform = hinge * Transform3D(Basis.IDENTITY, Vector3(WIDE / 2.0, TALL / 2.0, 0.022))
	_handles[i].prompt = "Close the door" if _open[i] else "Open the door"
	_solids[i].disabled = _moving.has(i) or _stood_in(i)


func _stood_in(i: int) -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var at := _hinges[i].to_local(player.global_position)
	return absf(at.z) < 0.36 and at.x > -0.36 and at.x < WIDE + 0.36 and absf(at.y) < 2.0


func capture() -> Variant:
	var turns: Array[float] = []
	for i: int in _open.size():
		turns.append((_hinges[i].rotation_degrees.y if not _moving.has(i) else OPEN) if _open[i] else 0.0)
	return turns


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), _open.size()):
		var turn := float(state[i])
		_open[i] = turn < -1.0
		_hinges[i].rotation_degrees.y = turn
		_show(i)
	set_process(true)
