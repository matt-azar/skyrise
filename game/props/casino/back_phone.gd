extends Prop
## The watch desk's telephone: three lines, and somebody on each.

const LINES: Array[String] = ["pit", "cage", "house"]
const NAMES: Array[String] = ["The pit", "The cage", "Mr. Marlowe"]

var _station: PropStation
var _receiver: Node3D
var _voice: Voice
var _calls: Array[int] = [0, 0, 0]
var _call := 0
var _lamps: Array[MeshInstance3D] = []


func _ready() -> void:
	remember()
	var red := "#8e2630 r0.25"
	var art := BowlingAssembly.new()
	art.prism(PackedVector2Array([Vector2(-0.1, 0), Vector2(0.1, 0), Vector2(0.095, 0.03), Vector2(-0.045, 0.1), Vector2(-0.095, 0.1)]), 0.19, Vector3.ZERO, red, Vector3(0, -90, 0))
	art.rounded(Vector3(0.07, 0.03, 0.05), 0.01, Vector3(0, 0.11, -0.07), red)
	for i: int in 3:
		art.rounded(Vector3(0.036, 0.004, 0.02), 0.001, Vector3(-0.05 + i * 0.05, 0.052, 0.062), "#ecdcb6 r0.5", Vector3(27, 0, 0))
		art.text(["PIT", "CAGE", "G.M."][i], 0.013, Vector3(-0.05 + i * 0.05, 0.0545, 0.0632), "#2a211a r0.6", "sign", Vector3(-63, 0, 0))
	part(art.build(), Vector3.ZERO)
	for i: int in 3:
		_lamps.append(rounded(Vector3(0.03, 0.012, 0.016), 0.004, Vector3(-0.05 + i * 0.05, 0.072, 0.028), "#6b5a34 r0.3"))
	_receiver = pivot(Vector3(0, 0.135, -0.07))
	var ear := BowlingAssembly.new()
	ear.tube([Vector3(-0.09, 0.005, 0), Vector3(-0.05, 0.018, 0), Vector3(0.05, 0.018, 0), Vector3(0.09, 0.005, 0)], 0.013, red, 10)
	for side: float in [-1.0, 1.0]:
		ear.lathe([Vector2(0.024, -0.02), Vector2(0.026, 0.0), Vector2(0.012, 0.016), Vector2(0, 0.017)], Vector3(side * 0.09, 0, 0), red, Vector3.ZERO, 14)
	part(ear.build(), Vector3.ZERO, _receiver)
	_voice = Voice.add_to(self, Vector3(0, 0.3, 0.1), -3.0)
	_station = station("Pick up the telephone", "[1]  The pit      [2]  The cage      [3]  Mr. Marlowe      [Esc]  Hang up", Vector3(0.24, 0.2, 0.24), Vector3(0, 0.09, 0), Vector3(0, 0.46, 0.4), Vector3(0, 0.07, 0))
	_station.field_of_view = 50.0
	_station.began.connect(func() -> void:
		sound("casino_back_receiver", Vector3(0, 0.12, 0), -6.0, 1.1)
		_lift(Transform3D(Basis(Vector3.BACK, 1.2), Vector3(-0.19, 0.24, 0.12))))
	_station.finished.connect(_hang_up)
	_station.pressed.connect(func(event: InputEvent) -> void:
		var number := Captions.picked(event)
		if number >= 0 and number < LINES.size():
			dial(number))


func capture() -> Variant:
	return _calls


func restore(state: Variant) -> void:
	for i: int in 3:
		_calls[i] = int(state[i])


func dial(number: int) -> void:
	_call += 1
	var mine := _call
	_voice.stop()
	for i: int in 3:
		_lamps[i].material_override = Blocks.material("#ffc978 g2" if i == number else "#6b5a34 r0.3")
	sound("click", Vector3(0, 0.05, 0.06), -8.0)
	_station.say_hint(NAMES[number] + "      [1] - [3]  Another line      [Esc]  Hang up")
	sound("casino_back_ringing", Vector3(0, 0.2, 0.1), -16.0)
	await get_tree().create_timer(2.0, false).timeout
	if mine != _call or not _station.in_use():
		return
	sound("casino_back_receiver", Vector3(0, 0.2, 0.1), -16.0)
	_voice.speak("casino_back/phone_%s_%d" % [LINES[number], _calls[number] % 2 + 1])
	_calls[number] += 1


func _hang_up() -> void:
	_call += 1
	_voice.stop()
	for lamp_: MeshInstance3D in _lamps:
		lamp_.material_override = Blocks.material("#6b5a34 r0.3")
	if is_inside_tree():
		sound("casino_back_receiver", Vector3(0, 0.12, 0), -4.0)
		_lift(Transform3D(Basis.IDENTITY, Vector3(0, 0.135, -0.07)))


func _lift(to: Transform3D) -> void:
	create_tween().tween_property(_receiver, "transform", to, 0.3).set_trans(Tween.TRANS_SINE)
