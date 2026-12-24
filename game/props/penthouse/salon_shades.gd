extends Prop
## Four motorized shades over the salon's tall windows. The house panel moves
## them, one just behind the other. Origin on the floor under the middle.

const GROUP := &"salon_shades"
const PLACES: Array[float] = [-5.4, -1.8, 1.8, 5.4]
const TOP := 7.14
const LONGEST := 6.8
const SECONDS := 7.0

## How far down each shade is, from 0 to 1.
var drops: Array[float] = [0.0, 0.0, 0.0, 0.0]
var goals: Array[float] = [0.0, 0.0, 0.0, 0.0]

var _cloths: Array[MeshInstance3D] = []
var _hems: Array[Node3D] = []
var _motor: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group(GROUP)
	for x: float in PLACES:
		_cloths.append(box(Vector3(3.24, 1.0, 0.006), Vector3(x, TOP, 0), "#c9b98f r0.95"))
		var hem := pivot(Vector3(x, TOP, 0))
		rounded(Vector3(3.26, 0.05, 0.03), 0.01, Vector3.ZERO, "pent_brass", hem)
		tube([Vector3(0, -0.02, 0), Vector3(0, -0.12, 0)], 0.003, "pent_brass", hem)
		ball(0.02, Vector3(0, -0.14, 0), "pent_brass", hem)
		_hems.append(hem)
	_motor = loop("loop_penthouse_shade", Vector3(0, 6.5, 0), -4.0, 24.0)
	set_process(false)
	_show()


func move_to(goal: float, instant := false) -> void:
	for i: int in 4:
		goals[i] = goal
		if instant:
			drops[i] = goal
	_start(instant)


## Moves one shade alone.
func move_one(i: int, goal: float) -> void:
	goals[i] = goal
	_start(false)


func is_moving() -> bool:
	return is_processing()


func _start(instant: bool) -> void:
	if instant:
		_motor.stop()
		set_process(false)
		_show()
	elif drops != goals:
		if not _motor.playing:
			_motor.play()
		set_process(true)


func _process(delta: float) -> void:
	var busy := false
	for i: int in 4:
		# Each motor is a little slower than the last.
		drops[i] = move_toward(drops[i], goals[i], delta / (SECONDS + i * 0.6))
		busy = busy or drops[i] != goals[i]
	_show()
	if not busy:
		_motor.stop()
		sound("click", Vector3(0, 5.0, 0), -10.0, 0.6)
		set_process(false)


func _show() -> void:
	for i: int in 4:
		var long := 0.12 + drops[i] * (LONGEST - 0.12)
		_cloths[i].scale.y = long
		_cloths[i].position.y = TOP - long / 2.0
		_hems[i].position.y = TOP - long
