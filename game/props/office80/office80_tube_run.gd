class_name Office80TubeRun
extends Prop
## A smoked glass pipe hung from the ceiling, joining tube stations. It does
## nothing until a capsule passes, so any number can be hung.

const PIPE := 0.054
const GLASS := "#54402c r0.07 a0.45"
const BRASS := Office80Capsule.BRASS
const SPEED := 6.0

## [x, y, z] corners from the prop's origin, in meters. They are rounded off.
@export var path: Array = [[-1.5, 2.7, 0], [1.5, 2.7, 0]]
## The letters of every station beyond the path's LAST point, "?" for the worn
## one. A capsule passes if only one end of its trip is among them.
@export var serves := "E"
## From the pipe's middle up to the ceiling.
@export var hanger := 0.3
@export var bend := 0.22

var _way := PackedVector3Array()
var _length := 0.0


func _ready() -> void:
	add_to_group(Office80TubeStation.RUNS)
	var corners := PackedVector3Array()
	for point: Variant in path:
		corners.append(point if point is Vector3 else Vector3(point[0], point[1], point[2]))
	if corners.size() < 2:
		return
	_way = Office80Weld.rounded(corners, bend)
	for i: int in _way.size() - 1:
		_length += _way[i].distance_to(_way[i + 1])
	var weld := Office80Weld.new()
	weld.tube(_way, PIPE, GLASS, 20)
	_collar(weld, _way[0], corners[1] - corners[0], false)
	_collar(weld, _way[-1], corners[-1] - corners[-2], false)
	for i: int in corners.size() - 1:
		var along := corners[i + 1] - corners[i]
		var start := 0.0 if i == 0 else minf(bend, along.length() / 2.0) + 0.02
		var end := along.length() - (0.0 if i == corners.size() - 2 else minf(bend, along.length() / 2.0) + 0.02)
		if i > 0:
			_collar(weld, corners[i] + along.normalized() * start, along, false)
		if i < corners.size() - 2:
			_collar(weld, corners[i] + along.normalized() * end, along, false)
		var count := maxi(1, roundi((end - start) / 1.6))
		for step: int in count:
			_collar(weld, corners[i] + along.normalized() * lerpf(start, end, (step + 0.5) / count), along, absf(along.normalized().y) < 0.3)
	part(weld.done(), Vector3.ZERO)


## A brass sleeve, hung on two rods from a plate on the ceiling if it is level.
func _collar(weld: Office80Weld, at: Vector3, along: Vector3, hung: bool) -> void:
	var sleeve := Shapes.lathe(PackedVector2Array([Vector2(PIPE, -0.02), Vector2(0.06, -0.02), Vector2(0.0635, -0.017), Vector2(0.0635, -0.011), Vector2(0.0595, -0.008),
			Vector2(0.0595, 0.008), Vector2(0.0635, 0.011), Vector2(0.0635, 0.017), Vector2(0.06, 0.02), Vector2(PIPE, 0.02)]), Blocks.material(BRASS), 24)
	weld.place(sleeve, Office80Weld.along(along, at))
	if not hung:
		return
	var side := along.cross(Vector3.UP).normalized() * 0.072
	for way: float in [-1.0, 1.0]:
		weld.tube(PackedVector3Array([at + side * way, at + side * way + Vector3.UP * hanger]), 0.0035, "#3a2c22 r0.5", 6)
	weld.tube(PackedVector3Array([at + side, at + side * 0.8 + Vector3.DOWN * 0.045, at + Vector3.DOWN * 0.067, at - side * 0.8 + Vector3.DOWN * 0.045, at - side]), 0.0045, "#3a2c22 r0.5", 6)
	var turn := Basis.looking_at(along.normalized())
	weld.place(Blocks.box_mesh(Vector3(0.19, 0.008, 0.04), "#3a2c22 r0.5"), Transform3D(turn, at + Vector3.UP * (hanger - 0.004)))


## Called on every run when something is sent anywhere.
func capsule_sent(from: String, to: String, start: Vector3, end: Vector3, seconds: float, delay: float) -> void:
	if serves.contains(from) == serves.contains(to) or _length == 0.0:
		return
	var onward := serves.contains(to)
	var first := to_global(_way[0 if onward else -1])
	var last := to_global(_way[-1 if onward else 0])
	var before := _blocks(start, first)
	var after := _blocks(last, end)
	var passing := minf(_length / SPEED, seconds)
	var wait := (seconds - passing) * before / maxf(before + after, 0.01)
	var capsule := Office80Capsule.passing()
	capsule.hide()
	add_child(capsule)
	var tween := create_tween()
	tween.tween_interval(delay + wait + 0.01)
	tween.tween_callback(func() -> void:
		capsule.show()
		loop("loop_office80_tube_run", Vector3.ZERO, -4.0, 14.0, capsule).play())
	tween.tween_method(func(part_done: float) -> void:
		_slide(capsule, part_done if onward else 1.0 - part_done), 0.0, 1.0, passing)
	tween.tween_callback(capsule.queue_free)


static func _blocks(from: Vector3, to: Vector3) -> float:
	var way := (to - from).abs()
	return way.x + way.y + way.z


func _slide(capsule: Node3D, part_done: float) -> void:
	var left := part_done * _length
	for i: int in _way.size() - 1:
		var span := _way[i].distance_to(_way[i + 1])
		if left <= span or i == _way.size() - 2:
			capsule.transform = Office80Weld.along(_way[i + 1] - _way[i], _way[i].lerp(_way[i + 1], left / span))
			return
		left -= span
