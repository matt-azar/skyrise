extends Prop
## A cello in its open case. It cannot be bowed lying down, but it can be
## plucked. Play the first five notes on the music stand and somebody goes on.

const STRINGS: Array[String] = ["c", "g", "d", "a"]
const OPEN: Array[int] = [36, 43, 50, 57]
const NOTES: Array[String] = ["C", "C sharp", "D", "E flat", "E", "F", "F sharp", "G", "A flat", "A", "B flat", "B"]
const HIGHEST := 7
const PHRASE: Array[int] = [9, 0, 5, 4, 2] # A C F E D.
const HINT := "[A] [D]  String      [W] [S]  Finger: %s      [Space]  Pluck      [Esc]  Step away"

var _string := 1
var _finger := 0
var _heard: Array[int] = []
var _lines: Array[MeshInstance3D] = []
var _ringing: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _dot: Node3D
var _station: PropStation
var _answering := false


func _ready() -> void:
	for i: int in 4:
		_lines.append(box(Vector3(0.0035 - i * 0.0005, 0.002, 0.66), Vector3(_across(i), 0.232, -0.13), "chrome"))
	_dot = pivot(Vector3.ZERO)
	ball(0.007, Vector3.ZERO, "#ffd090 g0.6", _dot)
	_dot.visible = false
	_station = station("Pluck the cello", "", Vector3(0.42, 0.14, 1.1), Vector3(0, 0.24, 0),
			Vector3(0.0, 1.05, 0.4), Vector3(0, 0.2, -0.13))
	_station.field_of_view = 55.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_choose.bind(0, 0))
	_station.finished.connect(func() -> void: _dot.visible = false)
	set_process(false)


func note() -> int:
	return OPEN[_string] + _finger


func pluck() -> void:
	sound("penthouse_cello_" + STRINGS[_string], Vector3(0, 0.25, 0), -2.0, 2.0 ** (_finger / 12.0))
	_ringing[_string] = 1.0
	set_process(true)
	_heard.append(note() % 12)
	if _heard.size() > PHRASE.size():
		_heard.pop_front()
	if _heard == PHRASE and not _answering:
		_answer()


func _process(delta: float) -> void:
	var still := true
	for i: int in 4:
		_ringing[i] = maxf(_ringing[i] - delta * 1.1, 0.0)
		still = still and _ringing[i] <= 0.0
		_lines[i].position.x = _across(i) + sin(Time.get_ticks_msec() * 0.09) * 0.0016 * _ringing[i]
	if still:
		set_process(false)


## Someone finishes the phrase, from the direction of the game room.
func _answer() -> void:
	_answering = true
	await get_tree().create_timer(2.6, false).timeout
	sound("penthouse_hum_answer", to_local(global_position + Vector3(-13.0, 1.4, 2.0)), 7.0)
	Captions.say(self, "(Somebody hums the next line, one room away.)", 6.0)
	fact("penthouse_answer")
	await get_tree().create_timer(12.0, false).timeout
	_answering = false


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		pluck()
	elif event.is_action_pressed(&"left"):
		_choose(-1, 0)
	elif event.is_action_pressed(&"right"):
		_choose(1, 0)
	elif event.is_action_pressed(&"forward"):
		_choose(0, -1)
	elif event.is_action_pressed(&"back"):
		_choose(0, 1)


func _choose(across: int, along: int) -> void:
	_string = clampi(_string + across, 0, 3)
	_finger = clampi(_finger + along, 0, HIGHEST)
	_dot.visible = true
	# A finger halves what is left of the string every twelve notes.
	_dot.position = Vector3(_across(_string), 0.238, 0.195 - 0.65 * 2.0 ** (-_finger / 12.0))
	_station.say_hint(HINT % NOTES[note() % 12])


func _across(i: int) -> float:
	return (i - 1.5) * 0.013
