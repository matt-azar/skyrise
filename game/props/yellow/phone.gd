extends YellowProp
## A wall telephone with a card of extensions. Every call takes a name off the card once
## nobody is reading it. The last number left is this telephone's own.

const NAMES: Array[String] = ["Leasing", "Building manager", "Lights", "Carpet", "Mail room", "Security", "The other tenant", "Ceiling", "Suite 1300"]
const LAST := 8
const HINT := "[1]-[9]  Dial      [Esc]  Hang up"
const REST := Transform3D(Basis.IDENTITY, Vector3(-0.062, 0.035, 0.062))
const LIFTED := Transform3D(Basis(Vector3(0, 0, 1), 0.35), Vector3(-0.23, 0.0, 0.16))

## Names still on the card, by number.
var listed: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7, 8]
var ringing := false

var _called := -1
var _gone: Array[int] = [] # Called, and off the card when it is next out of sight.
var _voice: Voice
var _line: AudioStreamPlayer3D
var _handset: Node3D
var _card: Label3D
var _station: PropStation
var _wait := 0.0
var _call_back := false
var _next_ring := 0.0


func _ready() -> void:
	remember()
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
	_card = label("", 0.0135, Vector3(0.166, 0.088, 0.0036), Color("2a2418"), "typed")
	_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_card.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_card.line_spacing = 18.0
	_station = station("Pick up the telephone", HINT, Vector3(0.24, 0.32, 0.12), Vector3(0, 0, 0.04),
			Vector3(0.09, 0.02, 0.5), Vector3(0.09, -0.01, 0))
	_station.began.connect(_pick_up)
	_station.finished.connect(_hang_up)
	_station.pressed.connect(_on_pressed)
	_voice = Voice.add_to(self, Vector3(0, 0, 0.2), -4.0)
	_voice.said.connect(_on_said)
	_line = loop("loop_yellow_dial", Vector3(0, 0, 0.15), -16.0, 5.0)
	_write()
	every(2.0, _tidy)


func is_listed(number: int) -> bool:
	return listed.has(number)


func capture() -> Variant:
	return {"listed": listed, "called": _gone, "back": _call_back}


func restore(state: Variant) -> void:
	listed.assign((state.get("listed", listed) as Array).map(func(one: Variant) -> int: return int(one)))
	_gone.assign((state.get("called", []) as Array).map(func(one: Variant) -> int: return int(one)))
	_call_back = state.get("back", false)
	_write()


func _write() -> void:
	var lines := PackedStringArray()
	for number: int in listed:
		lines.append("%d  %s" % [number + 1, NAMES[number]])
	_card.text = "\n".join(lines)


## Names go only while the card is out of sight. The last one stays.
func _tidy() -> void:
	if ringing and not _station.in_use():
		if _next_ring <= 0.0:
			ringing = false
			_station.prompt = "Pick up the telephone"
		else:
			_next_ring -= 1.0
			sound("yellow_ring", Vector3.ZERO, -5.0)
	if _station.in_use() or not is_unseen(Vector3(0.24, 0, 0.02)):
		return
	if not _gone.is_empty():
		for number: int in _gone:
			if number != LAST:
				listed.erase(number)
		_gone.clear()
		_write()
	elif _call_back and player_distance() > 5.0 and player_distance() < 16.0:
		_call_back = false
		ringing = true
		_next_ring = 6.0
		_station.prompt = "Answer the telephone"


func _pick_up() -> void:
	sound("yellow_receiver", Vector3.ZERO, -8.0)
	_move(LIFTED)
	if ringing:
		ringing = false
		_station.prompt = "Pick up the telephone"
		_called = -2
		_voice.speak("yellow/phone_back")
		return
	_called = -1
	_tone("loop_yellow_dial")


func _hang_up() -> void:
	_line.stop()
	_voice.quiet()
	_wait = 0.0
	_move(REST)
	sound("yellow_receiver", Vector3.ZERO, -8.0, 0.9)
	if _called >= 0:
		if not _gone.has(_called):
			_gone.append(_called)
		if _called == LAST and listed.size() <= 1:
			_call_back = true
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
		Captions.say(self, "It is busy.", 3.0)
	elif listed.has(_called):
		_voice.speak("yellow/phone_%d" % (_called + 1))
	else:
		_voice.speak("yellow/phone_gone")


func _on_said(_id: String) -> void:
	if _station.in_use():
		_tone("loop_yellow_dial")


func _tone(id: String) -> void:
	_line.stream = Sounds.stream(id)
	_line.play()


func _move(to: Transform3D) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_handset, "transform", to, 0.25)
