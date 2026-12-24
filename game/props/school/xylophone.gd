extends Prop
## A xylophone with eight bars. Play the Goodbye Song on it and wait.

const NOTES: Array[float] = [1.0, 1.1225, 1.2599, 1.3348, 1.4983, 1.6818, 1.8877, 2.0]
const COLORS: Array[String] = ["#b8332a r0.35", "#d9762b r0.35", "#e3b02e r0.35", "#4f8f4a r0.35", "#2f8a86 r0.35", "#2f5f9c r0.35", "#6b4a8f r0.35", "#b8332a r0.35"]
const SONG: Array[int] = [5, 3, 5, 3, 6, 5, 3, 2, 3, 4, 2, 3, 1, 1]
const ANSWER: Array[int] = [2, 3, 4, 2, 3, 1, 1]

var _bars: Array[Node3D] = []
var _mallet: Node3D
var _played: Array[int] = []


func _ready() -> void:
	for i: int in 8:
		var long := 0.24 - i * 0.012
		_bars.append(pivot(Vector3((i - 3.5) * 0.058, 0.06, 0)))
		rounded(Vector3(0.046, 0.012, long), 0.004, Vector3.ZERO, COLORS[i], _bars[i])
		words(str(i + 1), 0.026, Vector3(0, 0.0065, long * 0.28), Color("fdf8ea"), "bold", _bars[i]).rotation.x = -PI / 2.0
		for side: float in [-1.0, 1.0]:
			cylinder(0.004, 0.006, Vector3(0, 0.007, side * long * 0.4), SchoolKit.CHROME, _bars[i])
	_mallet = pivot(Vector3(0.1, 0.09, 0.1))
	ball(0.014, Vector3.ZERO, "#e8d9b0 r0.5", _mallet)
	tube([Vector3.ZERO, Vector3(0.06, 0.07, 0.22)], 0.004, "#c9975a r0.6", _mallet)
	var made := station("Play the xylophone", "[1] - [8]  Play      [Esc]  Step back", Vector3(0.52, 0.14, 0.3), Vector3(0, 0.06, 0), Vector3(0, 0.62, 0.42), Vector3(0, 0.05, -0.02))
	made.pressed.connect(func(event: InputEvent) -> void:
		var picked := Captions.picked(event)
		if picked >= 0 and picked < 8:
			strike(picked + 1))


func strike(bar: int) -> void:
	sound("school_xylophone", _bars[bar - 1].position, -5.0, NOTES[bar - 1])
	var hit := create_tween()
	var over := _bars[bar - 1].position + Vector3(0, 0.02, 0.01)
	_mallet.position = over + Vector3(0, 0.05, 0.01)
	hit.tween_property(_mallet, "position", over, 0.045)
	hit.tween_property(_mallet, "position", over + Vector3(0, 0.05, 0.02), 0.12)
	_played.append(bar)
	if _played.slice(-SONG.size()) == SONG:
		_played.clear()
		fact("school_goodbye_song")
		_answer()


## The end of it again, from somewhere down the hall.
func _answer() -> void:
	await get_tree().create_timer(3.6, false).timeout
	for bar: int in ANSWER:
		sound("school_xylophone", Vector3(9.0, 0.5, 6.0), -13.0, NOTES[bar - 1] * 0.97)
		await get_tree().create_timer(0.52, false).timeout
