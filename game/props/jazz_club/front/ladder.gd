class_name LullFrontLadder
extends Prop
## A step ladder in the stock room. From its top step the highest shelf can be seen, and what
## has been put where nobody would look. The still parts are the prop's boxes.

@export var focus := Vector3(0.2, 2.45, -0.75)

var climbed := 0

var _station: PropStation


func _ready() -> void:
	remember()
	_station = station("Climb the ladder", "[Esc]  Climb down", Vector3(0.5, 1.4, 0.6), Vector3(0, 0.75, 0.1), Vector3(0.05, 2.75, 0.2), focus)
	_station.began.connect(func() -> void:
		climbed += 1
		sound("creak", Vector3(0, 1, 0), -12.0, 1.2)
		await get_tree().create_timer(0.8, false).timeout
		if is_inside_tree() and _station.in_use():
			Captions.say(self, "The top shelf: a second door sign, both sides CLOSED. A horn, wrapped in calico. Forty-three hat boxes’ worth of dust, and one clean square.", 7.0))


func capture() -> int:
	return climbed


func restore(state: Variant) -> void:
	climbed = int(state)
