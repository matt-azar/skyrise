class_name CathedralTranseptLevel
extends Prop
## A mason's level: an A of oak with a plumb line. Pushed, the line comes back to the mark.
## The origin is on the shelf under it.

const LONG := 0.36

var _line: Node3D
var _time := 0.0
var _swing := 0.0


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		var leg := box(Vector3(0.035, 0.52, 0.02), Vector3(side * 0.13, 0.25, 0), CathedralTransept.OAK)
		leg.rotation.z = side * 0.5
	box(Vector3(0.3, 0.035, 0.018), Vector3(0, 0.15, 0), CathedralTransept.OAK)
	box(Vector3(0.003, 0.03, 0.002), Vector3(0, 0.15, 0.0105), CathedralTransept.IRON)
	_line = pivot(Vector3(0, 0.47, 0.022))
	cylinder(0.0012, LONG, Vector3(0, -LONG / 2.0, 0), "#d8cda8 r1", _line)
	lathe([Vector2(0, -0.05), Vector2(0.012, -0.015), Vector2(0.013, 0), Vector2(0.004, 0.008), Vector2(0, 0.012)], Vector3(0, -LONG, 0), "#6c6f74 r0.4 m0.8", _line)
	ball(0.006, Vector3.ZERO, CathedralTransept.IRON, _line)
	handle("Push the plumb line", Vector3(0.36, 0.5, 0.1), Vector3(0, 0.25, 0.02), func(_player: Player) -> void:
		_swing = 0.34
		_time = 0.0
		sound("cathedral_transept_tie", Vector3(0, 0.2, 0), -14.0, 1.4)
		set_process(true))
	set_process(false)


func _process(delta: float) -> void:
	_time += delta
	_swing *= exp(-delta * 0.42)
	_line.rotation.z = _swing * sin(_time * sqrt(9.81 / LONG))
	if _swing < 0.004:
		_line.rotation.z = 0.0
		set_process(false)
		if CathedralTransept.is_near(self, 4.0):
			Captions.say(self, "The line rests on the mark. The floor is level.", 3.5)
