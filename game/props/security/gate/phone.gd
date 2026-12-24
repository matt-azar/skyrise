extends Prop
## The gatehouse telephone. Five numbers are written on the wall beside it.

const NUMBERS: Array[Array] = [["The time", "time"], ["Lost property", "lost"], ["Complaints", "complaints"], ["The canteen", "canteen"], ["51", "ivy"]]
const REST := Vector3(0, 1.625, 0.13)

var _station: PropStation
var _receiver: Node3D
var _dial: Node3D
var _voice: Voice
var _tone: AudioStreamPlayer3D
var _call := 0


func _ready() -> void:
	var black := "#1c1a18 r0.22"
	_receiver = pivot(REST)
	tube([Vector3(-0.09, 0, 0), Vector3(-0.05, 0.012, 0), Vector3(0.05, 0.012, 0), Vector3(0.09, 0, 0)], 0.0125, black, _receiver)
	for side: float in [-1.0, 1.0]:
		lathe([Vector2(0, 0), Vector2(0.027, 0), Vector2(0.029, 0.008), Vector2(0.017, 0.03), Vector2(0, 0.032)], Vector3(side * 0.095, -0.028, 0), black, _receiver).rotation.z = side * 0.15
	_dial = pivot(Vector3(0, 1.45, 0.131))
	lathe([Vector2(0, 0), Vector2(0.062, 0), Vector2(0.06, 0.006), Vector2(0, 0.007)], Vector3.ZERO, "#e4d9b8 r0.5", _dial).rotation.x = PI / 2.0
	for i: int in 10:
		var turn := deg_to_rad(60.0 + i * 28.0)
		cylinder(0.0085, 0.003, Vector3(cos(turn) * 0.044, sin(turn) * 0.044, 0.007), "#1c1a18 r0.4", _dial).rotation.x = PI / 2.0
	cylinder(0.02, 0.003, Vector3(0, 0, 0.008), "#a5402c r0.5", _dial).rotation.x = PI / 2.0
	var card := pivot(Vector3(0.29, 1.47, 0.0))
	box(Vector3(0.21, 0.24, 0.004), Vector3(0, 0, 0.004), "#efe6cc r0.9", card)
	for i: int in NUMBERS.size():
		words("%d  %s" % [i + 1, NUMBERS[i][0]], 0.027, Vector3(-0.09, 0.085 - i * 0.042, 0.007), Color("1f3a5a") if i < 4 else Color("1f5a3c"), "hand", card).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tube([Vector3(-0.09, 1.3, 0.08), Vector3(-0.14, 1.12, 0.09), Vector3(-0.17, 1.2, 0.09), Vector3(-0.15, 1.4, 0.1), Vector3(-0.1, 1.6, 0.13)], 0.005, black)
	_voice = Voice.add_to(self, Vector3(0, 1.6, 0.2), 0.0)
	_voice.said.connect(func(_id: String) -> void:
		if _station.in_use():
			_offer())
	_tone = loop("loop_phone_dial", Vector3(0, 1.6, 0.2), -22.0, 5.0)
	_station = station("Pick up the telephone", "[1]-[5]  Dial     [Esc]  Hang up", Vector3(0.26, 0.42, 0.18), Vector3(0, 1.46, 0.1), Vector3(0.12, 1.6, 0.72), Vector3(0.11, 1.47, 0))
	_station.began.connect(_lift)
	_station.finished.connect(_hang_up)
	_station.pressed.connect(func(event: InputEvent) -> void:
		var pick := Captions.picked(event)
		if pick >= 0 and pick < NUMBERS.size():
			dial(pick))


func _lift() -> void:
	sound("phone_lift", REST, -8.0)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_receiver, "transform", Transform3D(Basis(Vector3.BACK, 1.3), Vector3(-0.2, 1.52, 0.3)), 0.35)
	_offer()


func _offer() -> void:
	_tone.play()
	Captions.offer(self, NUMBERS.map(func(one: Array) -> String: return one[0]))


func dial(i: int) -> void:
	_call += 1
	var mine := _call
	_tone.stop()
	if _voice.is_speaking():
		_voice.quiet()
	Captions.offer(self, [])
	sound("security_gate_dial", _dial.position, -10.0)
	var spin := create_tween().set_trans(Tween.TRANS_SINE)
	spin.tween_property(_dial, "rotation:z", -2.6, 0.5)
	spin.tween_property(_dial, "rotation:z", 0.0, 0.9)
	await get_tree().create_timer(1.9, false).timeout
	if mine == _call and is_inside_tree():
		_voice.speak("security_gate/" + String(NUMBERS[i][1]))


func _hang_up() -> void:
	_call += 1
	_tone.stop()
	if not is_inside_tree():
		return
	_voice.quiet()
	sound("phone_hang", REST, -8.0)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_receiver, "transform", Transform3D(Basis.IDENTITY, REST), 0.25)
