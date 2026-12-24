extends Prop
## The house phone. Four buttons, and somebody answers. Staff are at their desks,
## wherever those are.

var _station: PropStation
var _receiver: Node3D
var _voice: Voice
var _rest: Transform3D
var _call := 0
var _asked: Dictionary = {}


func _ready() -> void:
	var face := BowlingAssembly.new()
	var rooms: Array = GymBaths.data().phone
	for i: int in rooms.size():
		var y := 0.075 - i * 0.045
		face.rounded(Vector3(0.026, 0.026, 0.012), 0.004, Vector3(0.012, y, 0.062), rooms[i].color)
		face.text(str(i + 1), 0.018, Vector3(0.012, y, 0.0685), GymClub.WHITE, "round")
		face.text(rooms[i].label, 0.0165, Vector3(0.068, y, 0.0565), GymClub.INK, "round")
	part(face.build(), Vector3.ZERO)
	_receiver = pivot(Vector3(-0.072, 0, 0.075))
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.034, 0.2, 0.024), 0.011, Vector3(0, 0, 0.012), "#e4572e r0.3")
	for side: float in [-1.0, 1.0]:
		made.rounded(Vector3(0.046, 0.05, 0.04), 0.014, Vector3(0, side * 0.085, 0.0), "#e4572e r0.3")
	part(made.build(), Vector3.ZERO, _receiver)
	_rest = _receiver.transform
	var cord: Array[Vector3] = []
	for i: int in 80:
		var along := i / 79.0
		cord.append(Vector3(-0.07 - 0.02 * sin(along * PI) + cos(i * 0.95) * 0.007, -0.12 - 0.2 * sin(along * PI) + sin(i * 0.95) * 0.007, 0.055))
	tube(cord, 0.002, "#1d1f24 r0.5")
	_voice = Voice.add_to(self, Vector3(0, 0.1, 0.2), -4.0)
	_station = station("Pick up the house phone", "[1] - [%d]  Call      [Esc]  Hang up" % rooms.size(), Vector3(0.28, 0.32, 0.12), Vector3(0, 0, 0.06), Vector3(0.02, 0.04, 0.52), Vector3.ZERO)
	_station.field_of_view = 48.0
	_station.began.connect(func() -> void:
		_call += 1
		sound("phone_lift", Vector3.ZERO, -8.0)
		var up := Transform3D(Basis.from_euler(Vector3(0.2, 0.4, 0.5)), Vector3(-0.2, 0.05, 0.2))
		_move(up))
	_station.finished.connect(func() -> void:
		_call += 1
		_voice.quiet()
		if is_inside_tree():
			sound("phone_hang", Vector3.ZERO, -8.0)
			_move(_rest))
	_station.pressed.connect(func(event: InputEvent) -> void:
		var picked := Captions.picked(event)
		if picked >= 0 and picked < rooms.size():
			ring(picked))


func _move(to: Transform3D) -> void:
	var from := _receiver.transform
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(done: float) -> void: _receiver.transform = from.interpolate_with(to, done), 0.0, 1.0, 0.3)


func ring(which: int) -> void:
	_call += 1
	var mine := _call
	_voice.quiet()
	sound("button", Vector3(0.012, 0, 0.06), -6.0)
	sound("gym_baths_buzz", Vector3.ZERO, -14.0)
	await get_tree().create_timer(2.2, false).timeout
	if mine != _call or not is_inside_tree():
		return
	var lines: Array = GymBaths.data().phone[which].lines
	var asked := int(_asked.get(which, 0))
	_asked[which] = asked + 1
	_voice.speak("gym_baths/" + String(lines[asked % lines.size()]))
