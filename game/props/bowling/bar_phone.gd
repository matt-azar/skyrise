extends Prop
## The house phone, with a dial. Someone is nearly always on the other end.

const DIAL := Vector3(0, 0.0645, 0.0705)
const SLOPE := 0.86 # The dial leans back this much.
const OWN := "3551162" # EL 5-1162, printed in the matchbooks.
const RINGS := 2
const ANSWERS: Array[String] = [
	"\"Wrong number, dear. That's all right. Is it still raining there?\"",
	"\"We're closed Mondays.\" A pause. \"It isn't Monday.\"",
	"Pins falling, a long way off. Then somebody hangs up, gently.",
	"\"Tell Sal the last stool says thanks.\"",
	"\"Is that lane four? Your shoes are ready.\"",
]

var station_view: PropStation
## Another bar's telephone may have its own.
var own := OWN
var answers: Array[String] = ANSWERS
var paint := "#6e1d1e r0.2"

var _receiver: Node3D
var _rest: Transform3D
var _wheel: Node3D
var _tone: AudioStreamPlayer3D
var _line: AudioStreamPlayer3D
var _busy_tone: AudioStreamPlayer3D
var _dialed := ""
var _turning := false
var _waited := 0.0
var _answer := 0
var _call := 0


func _ready() -> void:
	for x: float in [-0.06, 0.06]:
		for z: float in [-0.028, 0.012]:
			tube([Vector3(x, 0.1, z), Vector3(x, 0.124, z)], 0.007, paint)
	_receiver = pivot(Vector3(0, 0.13, -0.008))
	tube([Vector3(-0.085, 0.004, 0), Vector3(-0.05, 0.02, 0), Vector3(0.05, 0.02, 0), Vector3(0.085, 0.004, 0)], 0.012, paint, _receiver)
	for side: float in [-1.0, 1.0]:
		lathe([Vector2(0, -0.022), Vector2(0.024, -0.022), Vector2(0.028, -0.016), Vector2(0.024, 0.004), Vector2(0.012, 0.012), Vector2(0, 0.013)], Vector3(side * 0.09, 0, 0), paint, _receiver)
	BarMesh.merge(_receiver)
	_rest = _receiver.transform
	var cord: Array[Vector3] = []
	for i: int in 90:
		var along := i / 89.0
		cord.append(Vector3(-0.115 - 0.05 * sin(along * PI) + cos(i * 0.9) * 0.005, 0.02 + 0.1 * along * along + sin(i * 0.9) * 0.005, -0.03 + 0.03 * along))
	tube(cord, 0.0016, "#3a1010 r0.5")
	var plate := pivot(DIAL)
	plate.rotation.x = SLOPE
	cylinder(0.046, 0.006, Vector3.ZERO, "#efe2c6 r0.4", plate)
	_wheel = pivot(Vector3(0, 0.006, 0), plate)
	# The finger wheel: a hub and spokes between ten holes.
	lathe([Vector2(0.040, -0.001), Vector2(0.043, -0.001), Vector2(0.043, 0.002), Vector2(0.040, 0.002)], Vector3.ZERO, "chrome", _wheel)
	cylinder(0.019, 0.003, Vector3(0, 0.0005, 0), "chrome", _wheel)
	for i: int in 10:
		var angle := deg_to_rad(60.0 - i * 30.0)
		var way := Vector3(cos(angle), 0, -sin(angle))
		var hole := TorusMesh.new()
		hole.inner_radius = 0.0058
		hole.outer_radius = 0.0078
		hole.rings = 18
		hole.ring_segments = 8
		hole.material = Blocks.material("chrome")
		part(hole, way * 0.0305, _wheel)
		var digit := words(str((i + 1) % 10), 0.0085, way * 0.0305 + Vector3(0, 0.0034, 0), Color("2a1c18"), "bold", plate)
		digit.rotation.x = -PI / 2.0
	tube([Vector3(0.034, 0.004, 0.030), Vector3(0.027, 0.0095, 0.022)], 0.0018, "chrome", plate)
	BarMesh.merge(_wheel)
	BarMesh.merge(plate)
	_tone = loop("loop_bowling_bar_dial_tone", Vector3(0, 0.2, 0.1), -20.0, 3.0)
	_line = loop("loop_bowling_bar_line", Vector3(0, 0.2, 0.1), -16.0, 3.0)
	_busy_tone = loop("loop_bowling_bar_busy", Vector3(0, 0.2, 0.1), -20.0, 3.0)
	station_view = station("Pick up the phone", "[1] - [9]  Dial      [Esc]  Hang up", Vector3(0.25, 0.16, 0.22), Vector3(0, 0.07, 0), Vector3(0.0, 0.34, 0.33), Vector3(0, 0.07, 0.02))
	station_view.field_of_view = 46.0
	station_view.began.connect(_lift)
	station_view.finished.connect(_hang_up)
	station_view.pressed.connect(_on_pressed)
	set_process(false)


func _lift() -> void:
	_call += 1
	_dialed = ""
	_waited = 0.0
	sound("bowling_bar_receiver", _rest.origin, -10.0)
	_tone.play()
	var up := Transform3D(Basis.from_euler(Vector3(0.3, 0.2, 1.1)), Vector3(-0.2, 0.25, 0.12))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_method(func(done: float) -> void: _receiver.transform = _rest.interpolate_with(up, done), 0.0, 1.0, 0.35)
	set_process(true)


func _hang_up() -> void:
	_call += 1
	set_process(false)
	for speaker: AudioStreamPlayer3D in [_tone, _line, _busy_tone]:
		speaker.stop()
	_wheel.rotation.y = 0.0
	_turning = false
	if not is_inside_tree():
		return
	Captions.hush(self)
	sound("bowling_bar_receiver", _rest.origin, -10.0, 0.85)
	var from := _receiver.transform
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(done: float) -> void: _receiver.transform = from.interpolate_with(_rest, done), 0.0, 1.0, 0.25)


func _on_pressed(event: InputEvent) -> void:
	var digit := Captions.picked(event) + 1
	if digit > 0 and not _turning and _dialed.length() < 7:
		dial(digit)


func dial(digit: int) -> void:
	_turning = true
	_tone.stop()
	_line.stop()
	_dialed += str(digit)
	var turn := deg_to_rad(60.0 + digit * 30.0)
	sound("bowling_bar_dial", DIAL, -8.0, 1.0)
	var mine := _call
	var tween := create_tween()
	tween.tween_property(_wheel, "rotation:y", -turn, 0.12 + digit * 0.035)
	tween.tween_property(_wheel, "rotation:y", 0.0, 0.18 + digit * 0.05)
	await tween.finished
	_turning = false
	if mine == _call and _dialed.length() == 7:
		_connect_call(mine)


func _connect_call(mine: int) -> void:
	if _dialed == own:
		_busy_tone.play()
		Captions.say(self, "Busy. You are calling this phone.")
		return
	for i: int in RINGS:
		await get_tree().create_timer(0.9, false).timeout
		if mine != _call:
			return
		sound("bowling_bar_ringing", Vector3(0, 0.2, 0.1), -16.0)
		await get_tree().create_timer(1.8, false).timeout
	if mine != _call:
		return
	sound("bowling_bar_receiver", Vector3(0, 0.2, 0.1), -20.0, 1.3)
	_line.play()
	_say(answers[_answer % answers.size()])
	_answer += 1
	fact("bar_phone")


func _say(line: String) -> void:
	Captions.say(self, line)


## Left alone, the tone gives up, and there is only a room somewhere.
func _process(delta: float) -> void:
	_waited += delta
	if _waited > 7.0 and _tone.playing:
		_tone.stop()
		_line.play()
		_waited = -10.0
	elif _waited > 0.0 and _waited < 1.0 and _line.playing and _dialed.is_empty():
		_waited = 1.0
		Captions.say(self, "A room, and someone in it being quiet.")
