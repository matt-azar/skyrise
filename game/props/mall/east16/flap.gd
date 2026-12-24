extends Prop
## A pet flap in the outside wall, sixteen floors up. It is as tall as a person.
## Nobody has written down what it is for.

const Stock := preload("res://game/props/mall/east16/stock.gd")
const SIZE := Vector3(1.24, 1.62, 0.03)

var _flap: Node3D
var _angle := 0.0
var _speed := 0.0
var _greeted := false


func _ready() -> void:
	_flap = pivot(Vector3(0, 1.75, 0.09))
	rounded(SIZE, 0.012, Vector3(0, -SIZE.y / 2, 0), "#c9c2d4 r0.25 a0.82", _flap)
	box(Vector3(SIZE.x, 0.05, 0.04), Vector3(0, -SIZE.y + 0.03, 0), "#1d1f24 r0.6", _flap)
	box(Vector3(SIZE.x, 0.04, 0.045), Vector3(0, -0.01, 0), "steel", _flap)
	handle("Push the flap", Vector3(SIZE.x, SIZE.y, 0.1), Vector3(0, 0.94, 0.1), func(_player: Player) -> void: push(-2.6))
	set_physics_process(true)


func push(how: float) -> void:
	_speed += how
	sound("mall_flap", Vector3(0, 0.6, 0.1), -5.0, 0.62)


func _physics_process(delta: float) -> void:
	if not Stock.near(self, 6.5):
		if not Stock.near(self, 9.0):
			_greeted = false
		return
	if not _greeted: # As if someone had only just gone through.
		_greeted = true
		_speed = 0.8
		sound("mall_flap", Vector3(0, 0.6, 0.1), -14.0, 0.62)
	if absf(_speed) < 0.002 and absf(_angle) < 0.002:
		return
	_speed -= (_angle * 11.0 + _speed * 0.8) * delta
	_angle = _angle + _speed * delta
	if _angle < -0.05: # It only opens inward a little before the wall is there.
		_angle = -0.05
		_speed = absf(_speed) * 0.55
	_flap.rotation.x = -_angle
