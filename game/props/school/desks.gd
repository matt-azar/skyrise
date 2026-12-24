class_name SchoolDesks
extends Prop
## A class set of desks. The chairs are up on them, legs in the air, until
## somebody takes one down and sits in it. The board is toward -Z.

const DESK := Vector2(0.6, 0.45)
const TOP := 0.7
const CUSHION := 0.43
const BACK := 0.46 # From a desk's middle to its chair's.
const SHELLS: Array[String] = ["#c4703a r0.45", "#3f7f78 r0.45", "#c79a3a r0.45"]

@export var columns := 5
@export var rows := 5
@export var extra := 0 # In a row of their own at the back.
## Meters from one desk to the next, across and back.
@export var gap: Array = [1.35, 1.3]
## Chairs already down.
@export var down: Array = []
@export var shell := 0
## Takes a chair down now and then, by itself.
@export var restless := false
## The place at the board that is the player's.
@export var yours := -1

var is_down: Array[bool] = []

var _chairs: MultiMesh
var _places: Array[Vector3] = []
var _handles: Array[Interactable] = []
var _seats: Array[Seat] = []
var _solids: Array[CollisionShape3D] = []

static var _desk: ArrayMesh
static var _shells: Dictionary[int, ArrayMesh] = {}


func _ready() -> void:
	remember()
	if restless:
		add_to_group(&"school_class_desks")
	for row: int in rows + (1 if extra > 0 else 0):
		var across := columns if row < rows else extra
		for column: int in across:
			_places.append(Vector3((column - (across - 1) / 2.0) * float(gap[0]), 0, row * float(gap[1])))
	if _desk == null:
		_desk = _make_desk()
	if not _shells.has(shell):
		_shells[shell] = make_chair(SHELLS[shell])
	var desks: Array[Transform3D] = []
	var chairs: Array[Transform3D] = []
	for i: int in _places.size():
		is_down.append(false)
		desks.append(Transform3D(Basis.IDENTITY, _places[i]))
		chairs.append(_chair_at(i, 0.0))
		Blocks.add_shape(self, "Desk%d" % i, Vector3(DESK.x, TOP, DESK.y), _places[i] + Vector3(0, TOP / 2.0, 0))
		_handles.append(handle("Take the chair down", Vector3(DESK.x, 0.5, DESK.y + 0.1), _places[i] + Vector3(0, TOP + 0.25, 0.03), func(_player: Player) -> void: put(i, not is_down[i])))
		_seats.append(null)
		_solids.append(null)
	SchoolKit.crowd(self, _desk, desks)
	_chairs = SchoolKit.crowd(self, _shells[shell], chairs).multimesh
	for which: Variant in down:
		put(int(which), true, true)


func capture() -> Variant:
	return is_down


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), is_down.size()):
		if bool(state[i]) != is_down[i]:
			put(i, bool(state[i]), true)


func take_one_down() -> void:
	var up := range(is_down.size()).filter(func(i: int) -> bool: return not is_down[i])
	if up.size() > 1:
		put(up.pick_random(), true, true)


func put(which: int, on_floor: bool, instant := false) -> void:
	if _seats[which] != null and _seats[which].sitter != null:
		return
	is_down[which] = on_floor
	var made := _handles[which]
	made.prompt = "Put the chair up" if on_floor else "Take the chair down"
	var reach := (made.get_child(0) as CollisionShape3D).shape as BoxShape3D
	reach.size.y = 0.1 if on_floor else 0.5
	made.position.y = TOP + reach.size.y / 2.0
	if on_floor:
		var seat := Seat.new()
		seat.position = _places[which] + Vector3(0, CUSHION, BACK + 0.02)
		seat.rotation.y = PI
		seat.size = Vector3(0.46, 0.9, 0.46)
		add_child(seat)
		_seats[which] = seat
		if which == yours:
			seat.used.connect(func(_player: Player) -> void:
				var school := School.of(self)
				if school != null:
					school.memory["sat"] = true)
		var solid := CollisionShape3D.new()
		solid.shape = BoxShape3D.new()
		(solid.shape as BoxShape3D).size = Vector3(0.4, 0.78, 0.38)
		solid.position = _places[which] + Vector3(0, 0.39, BACK)
		add_child(solid)
		_solids[which] = solid
	elif _seats[which] != null:
		_seats[which].queue_free()
		_solids[which].queue_free()
		_seats[which] = null
		_solids[which] = null
	var goal := 1.0 if on_floor else 0.0
	if instant:
		_chairs.set_instance_transform(which, _chair_at(which, goal))
		return
	sound("school_chair", _places[which] + Vector3(0, 0.7, 0.3), -9.0, randf_range(0.93, 1.07))
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(part: float) -> void:
		_chairs.set_instance_transform(which, _chair_at(which, part)), 1.0 - goal, goal, 0.55)


## 0 is upside down on the desk, 1 is on the floor behind it.
func _chair_at(which: int, part: float) -> Transform3D:
	var up := Vector3(0, TOP + CUSHION + 0.012, 0.045)
	var floor_at := Vector3(0, 0, BACK)
	var at := up.lerp(floor_at, part) + Vector3(0, 0, sin(part * PI) * 0.3)
	var jitter := sin(which * 12.9) * 0.05
	return Transform3D(Basis(Vector3.UP, PI + jitter) * Basis(Vector3.BACK, PI * (1.0 - part)), _places[which] + at)


static func _make_desk() -> ArrayMesh:
	var pieces: Array[Array] = [
		[Blocks.rounded_mesh(Vector3(DESK.x, 0.022, DESK.y), 0.008, "maple"), SchoolKit.at(0, TOP - 0.011, 0)],
		[Blocks.box_mesh(Vector3(DESK.x - 0.08, 0.004, DESK.y - 0.08), SchoolKit.STEEL), SchoolKit.at(0, TOP - 0.13, 0)],
		[Blocks.box_mesh(Vector3(DESK.x - 0.08, 0.11, 0.004), SchoolKit.STEEL), SchoolKit.at(0, TOP - 0.077, -DESK.y / 2.0 + 0.04)],
	]
	for side: float in [-1.0, 1.0]:
		pieces.append([Blocks.box_mesh(Vector3(0.004, 0.11, DESK.y - 0.08), SchoolKit.STEEL), SchoolKit.at(side * (DESK.x / 2.0 - 0.04), TOP - 0.077, 0)])
		for deep: float in [-1.0, 1.0]:
			pieces.append([SchoolKit.bar([Vector3(side * 0.25, TOP - 0.02, deep * 0.17), Vector3(side * 0.275, 0.012, deep * 0.205)], 0.012, SchoolKit.CHROME, 6), Transform3D.IDENTITY])
	return SchoolKit.join(pieces)


## A molded chair on steel legs, facing +Z.
static func make_chair(color: String) -> ArrayMesh:
	var pieces: Array[Array] = [
		[Blocks.rounded_mesh(Vector3(0.4, 0.022, 0.37), 0.01, color), SchoolKit.at(0, CUSHION - 0.011, 0.01)],
		[Blocks.rounded_mesh(Vector3(0.39, 0.09, 0.02), 0.009, color), SchoolKit.at(0, CUSHION + 0.035, -0.185, Vector3(-0.6, 0, 0))],
		[Blocks.rounded_mesh(Vector3(0.39, 0.27, 0.018), 0.008, color), SchoolKit.at(0, CUSHION + 0.215, -0.225, Vector3(-0.13, 0, 0))],
	]
	for side: float in [-1.0, 1.0]:
		pieces.append([SchoolKit.bar([Vector3(side * 0.2, 0.012, 0.2), Vector3(side * 0.165, CUSHION - 0.03, 0.13), Vector3(side * 0.165, CUSHION - 0.03, -0.13), Vector3(side * 0.2, 0.012, -0.2)], 0.0105, SchoolKit.CHROME, 6), Transform3D.IDENTITY])
	return SchoolKit.join(pieces)
