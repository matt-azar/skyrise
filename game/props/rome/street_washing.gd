class_name RomeStreetWashing
extends Prop
## Washing on a line over the court. Pull the rope and it all goes along. One thing on
## it is crimson, and everything next to it is now pink.

const HIGH := 2.42
const TRAVEL := 0.95

@export var wide := 7.4

var out := false

var _line: Node3D
var _wheels: Array[Node3D] = []
var _things: Array[Node3D] = []
var _time := 0.0
var _swing := 0.0


func _ready() -> void:
	remember()
	_line = pivot(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var wheel := pivot(Vector3(side * wide / 2.0, HIGH, 0))
		var made := BowlingAssembly.new()
		made.cylinder(0.07, 0.03, Vector3.ZERO, "rome_timber_moving", Vector3(90, 0, 0), 18)
		made.box(Vector3(0.1, 0.012, 0.034), Vector3.ZERO, "rome_oak")
		part(made.build(), Vector3.ZERO, wheel)
		_wheels.append(wheel)
	tube(_sagging(0.065), 0.006, "#b79a5c r0.95")
	tube([Vector3(-wide / 2.0, HIGH - 0.068, 0), Vector3(-wide / 4.0, HIGH - 0.12, 0), Vector3(wide / 4.0, HIGH - 0.12, 0), Vector3(wide / 2.0, HIGH - 0.068, 0)], 0.006, "#b79a5c r0.95")
	tube([Vector3(wide / 2.0 + 0.06, HIGH, 0.03), Vector3(wide / 2.0 + 0.07, 1.7, 0.05), Vector3(wide / 2.0 + 0.06, 1.0, 0.04)], 0.009, "#b79a5c r0.95")
	handle("Pull the washing line", Vector3(0.24, 1.1, 0.3), Vector3(wide / 2.0 + 0.06, 1.4, 0.06), func(_player: Player) -> void: pull())
	var clothes: Array[Array] = [ # where along, width, length, color, is a tunic
		[-2.75, 0.62, 0.95, "#e4d8bc", true], [-1.85, 0.8, 1.05, "#d9c8a0", false], [-0.95, 0.62, 0.95, "#d8a097", true], [-0.05, 0.75, 1.15, "", false],
		[0.85, 0.6, 0.9, "#dba9a0", true], [1.7, 0.7, 0.8, "#e2bfb4", false], [2.45, 0.3, 0.5, "#e8dcc2", false],
	]
	for i: int in clothes.size():
		var one := clothes[i]
		var thing := pivot(Vector3(one[0], _height(one[0]), 0), _line)
		var paint := Blocks.material("rome_crimson")
		if not String(one[3]).is_empty():
			paint = Blocks.material("rome_canvas").duplicate()
			(paint as StandardMaterial3D).albedo_color = Color(String(one[3]))
		thing.add_child(RomeStreet.cloth(RomeStreet.line(Vector3.ZERO, Vector3(0, -float(one[2]), 0)), Vector3.RIGHT, one[1], paint, 0.035, 2.5, i * 0.37))
		if one[4]:
			for side: float in [-1.0, 1.0]:
				var sleeve := RomeStreet.cloth(RomeStreet.line(Vector3(0, 0, 0), Vector3(side * 0.03, -0.3, 0), 5), Vector3.RIGHT, 0.26, paint, 0.012, 1.0, i * 0.2)
				sleeve.position.x = side * (float(one[1]) / 2.0 + 0.1)
				thing.add_child(sleeve)
		for x: float in [-0.4, 0.4]:
			box(Vector3(0.014, 0.075, 0.022), Vector3(x * float(one[1]), 0.0, 0), "#8a6238 r0.7", thing)
		_things.append(thing)
	_place(1.0 if out else -1.0)


func _height(x: float) -> float:
	return HIGH + 0.065 - 0.09 * (1.0 - pow(2.0 * x / wide, 2.0))


func _sagging(up: float) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i: int in 13:
		var x := wide * (i / 12.0 - 0.5)
		path.append(Vector3(x, _height(x) - 0.065 + up, 0))
	return path


func _place(along: float) -> void:
	_line.position.x = along * TRAVEL / 2.0
	for wheel: Node3D in _wheels:
		wheel.rotation.z = -along * 3.0


func pull() -> void:
	out = not out
	_swing = 1.0
	sound("rome_street_pulley", Vector3(wide / 2.0, HIGH, 0), -8.0)
	create_tween().tween_method(_place, -1.0 if out else 1.0, 1.0 if out else -1.0, 1.4).set_trans(Tween.TRANS_SINE)


## The wind has a hand in it too.
func _process(delta: float) -> void:
	_time += delta
	_swing = move_toward(_swing, 0.0, delta * 0.3)
	for i: int in _things.size():
		_things[i].rotation.x = sin(_time * 1.1 + i * 0.7) * 0.05 + sin(_time * 0.43 + i * 0.3) * 0.05
		_things[i].rotation.z = sin(_time * 4.6 + i) * 0.16 * _swing


func capture() -> Variant:
	return out


func restore(state: Variant) -> void:
	out = bool(state)
	_place(1.0 if out else -1.0)
