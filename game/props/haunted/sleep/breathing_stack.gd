class_name HauntedBreathingStack
extends HauntedSleep
## A stack of folded sheets on a shelf that rises and falls very slightly. A hand
## laid on it stops it until it is left alone.

const LINES: Array[String] = ["The sheets are warm."]

var is_awake := false

var _pile: Node3D
var _time := 0.0
var _wait := 0.0
var _touches := 0


func _ready() -> void:
	_pile = pivot(Vector3.ZERO)
	for i: int in 7:
		var one := rounded(Vector3(0.44, 0.034, 0.33), 0.014, Vector3(0.006 * sin(i * 2.1), 0.018 + 0.035 * i, 0.005 * cos(i * 3.0)), LINEN if i % 3 else "#beb49e r0.95", _pile)
		one.rotation.y = 0.02 * sin(i * 4.0)
		if i % 2 == 1:
			for j: int in 2:
				box(Vector3(0.43, 0.004, 0.002), Vector3(0.006 * sin(i * 2.1), 0.013 + 0.035 * i + 0.008 * j, 0.1655 + 0.005 * cos(i * 3.0)), "#4a5a7a r0.95", _pile)
	fuse(_pile)
	handle("Lay a hand on the sheets", Vector3(0.46, 0.3, 0.38), Vector3(0, 0.14, 0), func(_player: Player) -> void:
		is_awake = true
		_wait = 9.0
		_pile.scale = Vector3.ONE
		sound("hotel_sheet", Vector3(0, 0.2, 0), -22.0, 1.3)
		say_next(LINES, _touches)
		_touches += 1)
	tend(7.0)


func _process(delta: float) -> void:
	if is_awake:
		if not is_close(1.8):
			_wait -= delta
		if _wait <= 0.0:
			is_awake = false
		return
	_time = fmod(_time + delta, 5.0)
	var chest := smoothstep(0.0, 1.7, _time) - smoothstep(2.1, 4.3, _time)
	_pile.scale = Vector3(1.0 + 0.004 * chest, 1.0 + 0.035 * chest, 1.0 + 0.006 * chest)
