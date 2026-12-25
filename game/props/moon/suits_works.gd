class_name MoonSuitsWorks
extends MoonSuitsProp
## Base for the machines in the works. They follow the breaker board, and each step of
## bringing the power back has a lamp that turns amber when it is next.

const AMBER := Color("ffa020")
const DONE := Color("50d070")

var board: MoonSuitsBoard

var _steps: Dictionary[int, StandardMaterial3D] = {}


## Call at the end of _ready.
func join() -> void:
	FloorManager.when_complete(func() -> void:
		if not is_inside_tree():
			return
		board = get_tree().get_first_node_in_group(&"moon_suits_board") as MoonSuitsBoard
		if board != null:
			board.changed.connect(_refresh)
		_refresh())


func step_plate(number: int, at: Vector3) -> void:
	sign_words(str(number), 0.045, at + Vector3(0, 0, 0.007), PALE)
	_steps[number] = bead(at + Vector3(0.055, 0, 0.004), 0.013)


## True while a circuit is live. A machine without a board, as in a test of one prop, is.
func is_live(circuit: int) -> bool:
	return board == null or board.is_live(circuit)


func _refresh() -> void:
	var next := board.next_step() if board != null else 0
	for number: int in _steps:
		if next == number:
			light_up(_steps[number], AMBER, 2.6)
		else:
			light_up(_steps[number], DONE, 0.9 if next == 0 or number < next else 0.05)
	_on_power()


## For the machine to answer a change on the board.
func _on_power() -> void:
	pass
