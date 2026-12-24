extends HospitalConsultingProp
## The wall telephone. Peg Dunleavy answers from the switchboard, before the dial tone.

const LINES: Array[String] = ["phone_1", "phone_2", "phone_3", "phone_4"]

var _station: PropStation
var _receiver: Node3D
var _voice: Voice
var _calls := 0


func _ready() -> void:
	_receiver = pivot(Vector3(-0.125, 0.02, 0.07))
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.03, 0.17, 0.026), 0.011, Vector3(0, 0, 0.01), "#1a1817 r0.3")
	for side: float in [-1.0, 1.0]:
		made.cylinder(0.025, 0.028, Vector3(0, side * 0.082, 0.0), "#1a1817 r0.3", Vector3(90, 0, 0), 20)
	part(made.build(), Vector3.ZERO, _receiver)
	var face := BowlingAssembly.new()
	face.box(Vector3(0.04, 0.012, 0.05), Vector3(-0.115, 0.055, 0.05), STEEL)
	for i: int in 10:
		var turn := lerpf(-2.4, 1.9, i / 9.0)
		face.cylinder(0.0075, 0.003, Vector3(0.02 + sin(turn) * 0.036, 0.04 + cos(turn) * 0.036, 0.1095), "#ece4cc r0.5", Vector3(90, 0, 0), 12)
		face.text(str((i + 1) % 10), 0.009, Vector3(0.02 + sin(turn) * 0.036, 0.04 + cos(turn) * 0.036, 0.1115), INK, "sign")
	face.rounded(Vector3(0.1, 0.03, 0.002), 0.001, Vector3(0.02, -0.055, 0.0915), PAPER)
	face.text("CONSULTING  39", 0.0105, Vector3(0.02, -0.055, 0.093), INK, "typed")
	var cord: Array[Vector3] = []
	for i: int in 70:
		var along := i / 69.0
		cord.append(Vector3(-0.125 + 0.07 * along + cos(i * 1.0) * 0.006, -0.07 - 0.19 * sin(along * PI) - 0.05 * along + sin(i * 1.0) * 0.006, 0.055))
	face.tube(cord, 0.0022, "#1a1817 r0.5", 5)
	part(face.build(), Vector3.ZERO)
	_voice = Voice.add_to(self, Vector3(0, 0.1, 0.2), -4.0)
	_station = station("Pick up the telephone", "[Esc]  Hang up", Vector3(0.32, 0.36, 0.14), Vector3(-0.02, 0, 0.07), Vector3(0.02, 0.06, 0.56), Vector3(0, 0.0, 0.05))
	_station.field_of_view = 48.0
	_station.began.connect(func() -> void:
		_round += 1
		sound("hotel_receiver_up", Vector3.ZERO, -8.0)
		_move(Transform3D(Basis.from_euler(Vector3(0.2, 0.4, 0.5)), Vector3(-0.22, 0.09, 0.24)))
		if await still_here(0.9):
			_voice.speak("hospital_consulting/" + LINES[_calls % LINES.size()])
			_calls += 1)
	_station.finished.connect(func() -> void:
		_round += 1
		_voice.quiet()
		if is_inside_tree():
			sound("hotel_receiver_down", Vector3.ZERO, -8.0)
			_move(Transform3D(Basis.IDENTITY, Vector3(-0.125, 0.02, 0.07))))
	Hospital.listen_to(self, "loop_hospital_consulting_heard_line", "Very small conversations, miles of them.")


func _move(to: Transform3D) -> void:
	var from := _receiver.transform
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(done: float) -> void: _receiver.transform = from.interpolate_with(to, done), 0.0, 1.0, 0.3)
