extends YellowProp
## A wall telephone with a card of the building's extensions. The last one on the card is
## this telephone's own, so it is busy.

const NAMES: Array[String] = ["Leasing", "Building manager", "Electrical", "Carpet", "Mail room", "Security", "Lobby desk", "Ceiling contractor", "Suite 1300"]
const LAST := 8
const HINT := "[1]-[9]  Dial      [Esc]  Hang up"
const REST := Transform3D(Basis.IDENTITY, Vector3(-0.062, 0.035, 0.062))
const LIFTED := Transform3D(Basis(Vector3(0, 0, 1), 0.35), Vector3(-0.23, 0.0, 0.16))

var _called := -1
var _voice: Voice
var _line: AudioStreamPlayer3D
var _handset: Node3D
var _station: PropStation
var _wait := 0.0


func _ready() -> void:
	rounded(Vector3(0.2, 0.29, 0.05), 0.012, Vector3(0, 0, 0.025), "#c9bd90 r0.35")
	rounded(Vector3(0.09, 0.05, 0.012), 0.004, Vector3(0.035, 0.105, 0.052), "#4a4536 r0.5")
	box(Vector3(0.03, 0.022, 0.03), Vector3(-0.062, 0.125, 0.052), "#c9bd90 r0.35")
	box(Vector3(0.03, 0.022, 0.03), Vector3(-0.062, -0.062, 0.052), "#c9bd90 r0.35")
	for i: int in 12:
		var at := Vector3(0.005 + (i % 3) * 0.03, 0.045 - floori(i / 3.0) * 0.027, 0.053)
		rounded(Vector3(0.021, 0.018, 0.009), 0.003, at, "#efe8cf r0.4")
		label("123456789*0#"[i], 0.011, at + Vector3(0, 0, 0.0052))
	_handset = pivot(REST.origin)
	rounded(Vector3(0.032, 0.17, 0.02), 0.009, Vector3(0, 0, 0.014), "#c9bd90 r0.35", _handset)
	for end: float in [-1.0, 1.0]:
		rounded(Vector3(0.046, 0.046, 0.03), 0.012, Vector3(0, end * 0.078, 0), "#c9bd90 r0.35", _handset)
	var cord: Array[Vector3] = []
	for i: int in 60:
		var along := i / 59.0
		cord.append(Vector3(-0.062 - 0.05 * sin(PI * along) + sin(i * 1.9) * 0.006, -0.07 - 0.34 * sin(PI * along) * (1.0 - 0.35 * along) - 0.07 * along, 0.04 + cos(i * 1.9) * 0.006))
	tube(cord, 0.0022, "#b9ad80 r0.4")
	box(Vector3(0.17, 0.25, 0.003), Vector3(0.24, 0.0, 0.0015), "#f0ead2 r0.9")
	label("EXTENSIONS", 0.013, Vector3(0.24, 0.108, 0.0036), Color("7a2a18"))
	var lines := PackedStringArray()
	for number: int in NAMES.size():
		lines.append("%d  %s" % [number + 1, NAMES[number]])
	var card := label("\n".join(lines), 0.0135, Vector3(0.166, 0.088, 0.0036), Color("2a2418"), "typed")
	card.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	card.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	card.line_spacing = 18.0
	_station = station("Pick up the telephone", HINT, Vector3(0.24, 0.32, 0.12), Vector3(0, 0, 0.04),
			Vector3(0.09, 0.02, 0.5), Vector3(0.09, -0.01, 0))
	_station.began.connect(_pick_up)
	_station.finished.connect(_hang_up)
	_station.pressed.connect(_on_pressed)
	_voice = Voice.add_to(self, Vector3(0, 0, 0.2), -4.0)
	_voice.said.connect(_on_said)
	_line = loop("loop_yellow_dial", Vector3(0, 0, 0.15), -16.0, 5.0)


func _pick_up() -> void:
	sound("yellow_receiver", Vector3.ZERO, -8.0)
	_move(LIFTED)
	_called = -1
	_tone("loop_yellow_dial")


func _hang_up() -> void:
	_line.stop()
	_voice.quiet()
	_wait = 0.0
	_move(REST)
	sound("yellow_receiver", Vector3.ZERO, -8.0, 0.9)
	_called = -1


func _on_pressed(event: InputEvent) -> void:
	var number := Captions.picked(event)
	if number >= 0:
		dial(number)


func dial(number: int) -> void:
	if _called != -1:
		return
	_line.stop()
	sound("yellow_key", Vector3(0, 0, 0.05), -10.0, 0.9 + number * 0.03)
	_called = number
	_wait = 2.6
	sound("yellow_ringback", Vector3(0, 0, 0.1), -12.0)


func _process(delta: float) -> void:
	if _wait <= 0.0:
		return
	_wait -= delta
	if _wait <= 0.0 and _station.in_use():
		_connect()


func _connect() -> void:
	if _called == LAST:
		_tone("loop_yellow_busy") # It is already in use.
		Captions.say(self, "The line is busy.", 3.0)
	else:
		_voice.speak("yellow/phone_%d" % (_called + 1))


func _on_said(_id: String) -> void:
	if _station.in_use():
		_tone("loop_yellow_dial")


func _tone(id: String) -> void:
	_line.stream = Sounds.stream(id)
	_line.play()


func _move(to: Transform3D) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_handset, "transform", to, 0.25)
