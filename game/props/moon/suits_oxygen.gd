extends MoonSuitsWorks
## Five tanks, a dial that has never moved, and a valve with a ball that floats in the flow.

const TUBE := Vector3(0.62, 1.67, 0.085)
const FLOWS: Array[float] = [0.02, 0.10, 0.19, 0.29]

var flow := 1

var _hand: Node3D
var _ball: MeshInstance3D
var _knob: Node3D
var _shiver := 0.0
var _height := 0.1


func _ready() -> void:
	_hand = needle(Vector3(-0.55, 1.83, 0.042), 0.12, "OXYGEN")
	sign_words("SOME", 0.017, Vector3(-0.612, 1.755, 0.051))
	sign_words("PLENTY", 0.017, Vector3(-0.49, 1.755, 0.051))
	for i: int in 5:
		tape(["1", "2", "3", "SPARE", "SPARE SPARE"][i], 0.026, Vector3(-0.74 + 0.37 * i, 0.85, 0.402))
	_ball = ball(0.013, TUBE, "#d2571e r0.3")
	_knob = wheel(Vector3(0.62, 1.55, 0.09), 0.04)
	tape("BREEZE", 0.018, Vector3(0.62, 1.485, 0.04))
	handle("Tap the glass", Vector3(0.3, 0.3, 0.12), Vector3(-0.55, 1.83, 0.08), func(_player: Player) -> void:
		sound("moon_suits_tap_glass", Vector3(-0.55, 1.83, 0.06), -10.0)
		_shiver = 1.0
		set_process(true)
		Captions.say(self, "Plenty."))
	handle("Turn up the breeze", Vector3(0.2, 0.55, 0.16), Vector3(0.62, 1.72, 0.1), func(_player: Player) -> void:
		flow = (flow + 1) % FLOWS.size()
		sound("moon_suits_valve", _knob.position, -9.0, 1.2)
		turn_to(_knob, "rotation:z", -TAU * flow / 4.0, 0.5)
		set_process(true))
	join()


func _on_power() -> void:
	set_process(true)


func _process(delta: float) -> void:
	_shiver = move_toward(_shiver, 0.0, delta * 0.8)
	point(_hand, 0.93 - 0.06 * _shiver * absf(sin(_shiver * 40.0)))
	var goal := FLOWS[flow] if is_live(MoonSuitsBoard.AIR) else 0.0
	_height = lerpf(_height, goal, 1.0 - exp(-3.0 * delta))
	_ball.position.y = TUBE.y + _height + (0.004 * sin(Time.get_ticks_msec() * 0.013) if goal > 0.05 else 0.0)
	if not is_near(6.0) and _shiver <= 0.0:
		set_process(false)
		_ball.position.y = TUBE.y + goal
