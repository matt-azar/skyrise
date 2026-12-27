extends Prop
## The steel cabinet for samples no one has touched. The right-hand gloves can be used to turn the one inside.

const Pieces := preload("res://game/props/mall/pieces.gd")
const MIDDLE := 0.66 # Between the two open ports.
const FLOOR_AT := 0.937
const HANDS_AT := 1.115
const RING := Vector3(0.19, 1.07, 0.4)
const REACH := Vector3(0.26, 0, 0.17)

var _station: PropStation
var _gloves: Array[Node3D] = []
var _at := Vector2(0.19, 0.1)
var _stone: Node3D
var _goal := 0.7
var _is_pressing := false


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		var glove := pivot(Vector3.ZERO)
		part(Pieces.of("moon_glove_box", "Glove"), Vector3.ZERO, glove).scale = Vector3(side, 1, 0.8)
		_gloves.append(glove)
	_stone = pivot(Vector3(MIDDLE, FLOOR_AT, -0.04))
	lathe([Vector2(0, 0), Vector2(0.085, 0), Vector2(0.09, 0.006), Vector2(0.09, 0.012), Vector2(0, 0.012)], Vector3.ZERO, "#8b9194 r0.35 m0.8", _stone)
	_station = station("Put your hands in the gloves", "[W] [A] [S] [D] or [Mouse]  Move your hands     [Space]  Turn the rock     [Esc]  Step back", Vector3(0.8, 0.7, 0.2), Vector3(MIDDLE, 1.2, 0.4), Vector3(MIDDLE, 1.6, 0.66), Vector3(MIDDLE, 1.0, -0.04))
	_station.field_of_view = 52.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			_move((event as InputEventMouseMotion).screen_relative * 0.0009))
	_station.began.connect(set_process.bind(true))
	_reach(0.0)
	set_process(false)
	FloorManager.when_complete(_lay_stone)


func _lay_stone() -> void:
	var rocks := MoonLabRocks.of(self)
	if rocks == null:
		return
	var stone := rocks.stone(3, 0.15)
	stone.position.y = 0.011
	_stone.add_child(stone)
	_stone.rotation.y = _goal


func _move(by: Vector2) -> void:
	_at.x = clampf(_at.x + by.x, 0.09, REACH.x)
	_at.y = clampf(_at.y + by.y, 0.0, REACH.z)


func _reach(delta: float) -> void:
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var goal := Vector3(MIDDLE + side * _at.x, HANDS_AT - (0.045 if _is_pressing else 0.0), _at.y)
		var glove := _gloves[i]
		glove.position = goal if delta == 0.0 else glove.position.lerp(goal, 1.0 - exp(-9.0 * delta))
		var to := Vector3(MIDDLE + side * RING.x, RING.y, RING.z) - glove.position
		glove.rotation.y = clampf(atan2(to.x, to.z), -0.9, 0.9)


func _process(delta: float) -> void:
	if _station.in_use():
		_move(_station.stick() * delta * 0.3)
		var was := _is_pressing
		_is_pressing = _station.is_held()
		if _is_pressing and not was:
			_touch()
	else:
		_at = Vector2(0.19, 0.1)
		_is_pressing = false
		if is_equal_approx(_stone.rotation.y, _goal) and _gloves[0].position.distance_to(Vector3(MIDDLE - _at.x, HANDS_AT, _at.y)) < 0.002:
			set_process(false)
	_reach(delta)
	_stone.rotation.y = move_toward(_stone.rotation.y, _goal, delta * 1.6)


func _touch() -> void:
	if _at.x < 0.17 and _at.y < 0.14:
		_goal += PI / 4.0
		sound("moon_lab_rock", _stone.position, -14.0, 1.4)
	else:
		sound("moon_lab_wipe", _stone.position, -18.0, 1.3)
