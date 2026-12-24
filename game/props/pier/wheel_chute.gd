class_name PierWheelChute
extends RefCounted
## The way down the Lighthouse Slide, from the origin of the tower. It has to match
## `chute_path` in tools/floors/pier_wheel.py, which builds the boards.

const TURN := 990 # Degrees.
const Y0 := 12.06
const Y1 := 0.55
const OUT := 3.0
const SKID := 2.05 # How far riders go along the mats at the bottom.
const BANK := 0.17 # Radians.

## Where the chute's boards end, and where the rider does.
var end := 0.0
var length := 0.0

var _points := PackedVector3Array()
var _far := PackedFloat32Array() # How far along each point is.


func _init() -> void:
	var fall := PackedFloat32Array([0.0])
	for a: int in TURN:
		fall.append(fall[a] + smoothstep(0.0, 60.0, a) * (1.0 - 0.6 * smoothstep(900.0, 990.0, a)))
	for i: int in 4:
		_points.append(Vector3(-0.95 + 0.95 * i / 4.0, Y0, _radius(Y0)))
	for a: int in TURN + 1:
		var y := Y0 - (Y0 - Y1) * fall[a] / fall[TURN]
		_points.append(Vector3(sin(deg_to_rad(a)) * _radius(y), y, cos(deg_to_rad(a)) * _radius(y)))
	var x := _points[-1].x
	for i: int in range(1, 31):
		var t := i / 30.0
		_points.append(Vector3(x, Y1 - 0.3 * t * (1.25 - 0.25 * t), OUT * t))
	var lip := _points[-1]
	var boards := _points.size()
	for i: int in range(1, 21):
		var t := i / 20.0
		_points.append(Vector3(x, maxf(lip.y - 0.9 * t * t * SKID, 0.05), OUT + SKID * t))
	for i: int in _points.size():
		_far.append(0.0 if i == 0 else _far[i - 1] + _points[i].distance_to(_points[i - 1]))
	end = _far[boards - 1]
	length = _far[-1]


func point(along: float) -> Vector3:
	along = clampf(along, 0.0, length)
	var i := clampi(_far.bsearch(along), 1, _far.size() - 1)
	return _points[i - 1].lerp(_points[i], (along - _far[i - 1]) / maxf(_far[i] - _far[i - 1], 0.0001))


## Which way the chute goes there, a step long.
func way(along: float) -> Vector3:
	along = clampf(along, 0.12, length - 0.12)
	return (point(along + 0.12) - point(along - 0.12)).normalized()


## True on the winding part.
func bends(along: float) -> bool:
	return along > 1.2 and along < end - OUT


static func _radius(y: float) -> float:
	return 1.75 - 0.7 * y / 13.0 + 0.49
