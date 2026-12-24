class_name CathedralSchoolBird
extends Prop
## One of the stone sea birds. Each is hollow, with a hole in its back, and whistles
## one note of a scale. Blown in order, the eight are answered by a ninth.

const FLOCK := &"cathedral_school_birds"
const NOTES: Array[int] = [74, 76, 78, 79, 81, 83, 85, 86, 90]
const MADE_AT := 81
const LAST := 7

@export var number := 0

signal answered

var _next := 0


func _ready() -> void:
	add_to_group(FLOCK)
	var said: Array = CathedralSchoolKit.words().birds[number]
	handle("Blow in the %s’s back" % said[0], Vector3(0.36, 0.5, 0.34), Vector3(0, 0.18, 0.17), func(_player: Player) -> void:
		Captions.say(self, said[1], 4.0)
		whistle()
		get_tree().call_group(FLOCK, &"heard", number))


func whistle(volume := -4.0) -> void:
	sound("cathedral_school_bird", Vector3(0, 0.2, 0.15), volume, pow(2.0, (NOTES[number] - MADE_AT) / 12.0))


## The first of the row listens for all of them.
func heard(which: int) -> void:
	if number != 0:
		return
	_next = _next + 1 if which == _next else (1 if which == 0 else 0)
	if _next <= LAST:
		return
	_next = 0
	await get_tree().create_timer(1.8, false).timeout
	if not is_inside_tree():
		return
	Captions.say(self, CathedralSchoolKit.words().ninth, 6.0)
	for bird: Node in get_tree().get_nodes_in_group(FLOCK):
		if (bird as CathedralSchoolBird).number in [0, 2, 4, 7, 8]:
			(bird as CathedralSchoolBird).whistle(-9.0 if (bird as CathedralSchoolBird).number < 8 else 2.0)
	answered.emit()
