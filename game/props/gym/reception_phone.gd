extends Prop
## The house telephone. Six buttons ring the parts of the club, and one rings here.

const LINES: Array[Array] = [
	["POOL", "phone_pool", GymClub.COBALT], ["COURT", "phone_court", GymClub.ORANGE], ["BATHS", "phone_baths", GymClub.GREEN],
	["WEIGHTS", "phone_weights", GymClub.YELLOW], ["BOXING", "phone_boxing", GymClub.INK], ["DESK", "phone_desk", GymClub.WHITE],
]

var _receiver: Node3D
var _rest: Transform3D
var _keys: Array[MeshInstance3D] = []
var _station: PropStation
var _tone: AudioStreamPlayer3D
var _ringing: AudioStreamPlayer3D
var _voice: Voice
var _call := 0


func _ready() -> void:
	_receiver = pivot(Vector3(0, 0.1, -0.055))
	var shape := BowlingAssembly.new()
	shape.tube([Vector3(-0.09, 0.0, 0), Vector3(-0.055, 0.022, 0), Vector3(0.055, 0.022, 0), Vector3(0.09, 0.0, 0)], 0.013, GymClub.ORANGE)
	for side: float in [-1.0, 1.0]:
		shape.lathe([Vector2(0, -0.022), Vector2(0.026, -0.022), Vector2(0.029, -0.014), Vector2(0.024, 0.006), Vector2(0, 0.013)], Vector3(side * 0.088, 0, 0), GymClub.ORANGE)
	part(shape.build(), Vector3.ZERO, _receiver)
	_rest = _receiver.transform
	var cord: Array[Vector3] = []
	for i: int in 70:
		var along := i / 69.0
		cord.append(Vector3(-0.125 - 0.03 * sin(along * PI) + cos(i * 0.9) * 0.005, 0.012 + 0.08 * along * along + sin(i * 0.9) * 0.005, -0.05 + 0.05 * (1.0 - along)))
	tube(cord, 0.0016, "#8a3018 r0.5")
	var face := pivot(Vector3(0, 0.0555, 0.02))
	face.rotation.x = 0.29
	var plate := BowlingAssembly.new()
	plate.rounded(Vector3(0.2, 0.004, 0.13), 0.0018, Vector3(0, 0.0045, 0), GymClub.WHITE)
	for i: int in LINES.size():
		var at := _key_at(i)
		plate.text(LINES[i][0], 0.0085, at + Vector3(0, 0.0008, 0.02), GymClub.INK, "bold", Vector3(-90, 0, 0))
		plate.text(str(i + 1), 0.0085, at + Vector3(-0.022, 0.0008, 0), GymClub.INK, "bold", Vector3(-90, 0, 0))
	part(plate.build(), Vector3.ZERO, face)
	for i: int in LINES.size():
		_keys.append(rounded(Vector3(0.026, 0.01, 0.02), 0.003, _key_at(i) + Vector3(0, 0.003, 0), String(LINES[i][2]), face))
	_tone = loop("loop_phone_dial", Vector3(0, 0.2, 0), -24.0, 3.0)
	_ringing = loop("loop_phone_ringback", Vector3(0, 0.2, 0), -20.0, 3.0)
	_voice = Voice.add_to(self, Vector3(0, 0.25, 0), -6.0)
	_station = station("Pick up the telephone", "[1] to [6]  Call      [Esc]  Hang up", Vector3(0.26, 0.15, 0.24), Vector3(0, 0.08, 0), Vector3(0, 0.38, 0.3), Vector3(0, 0.06, 0.0))
	_station.field_of_view = 48.0
	_station.began.connect(_lift)
	_station.finished.connect(_hang_up)
	_station.pressed.connect(func(event: InputEvent) -> void:
		var which := Captions.picked(event)
		if which >= 0 and which < LINES.size():
			call_line(which))


func _key_at(i: int) -> Vector3:
	return Vector3(-0.062 + (i % 3) * 0.062, 0.0068, -0.032 + (i / 3) * 0.052)


func _lift() -> void:
	sound("phone_lift", _rest.origin, -8.0)
	_tone.play()
	_swing(Transform3D(Basis.from_euler(Vector3(0.3, 0.2, 1.1)), Vector3(-0.21, 0.24, 0.08)))


func _hang_up() -> void:
	_call += 1
	_tone.stop()
	_ringing.stop()
	if not is_inside_tree():
		return
	_voice.quiet()
	sound("phone_hang", _rest.origin, -8.0)
	_swing(_rest)


func _swing(to: Transform3D) -> void:
	var from := _receiver.transform
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(done: float) -> void: _receiver.transform = from.interpolate_with(to, done), 0.0, 1.0, 0.3)


func call_line(which: int) -> void:
	_call += 1
	var mine := _call
	_voice.quiet()
	_tone.stop()
	sound("button", _keys[which].position, -10.0)
	var press := create_tween()
	press.tween_property(_keys[which], "position:y", _key_at(which).y - 0.001, 0.05)
	press.tween_property(_keys[which], "position:y", _key_at(which).y + 0.003, 0.12)
	_ringing.play()
	await get_tree().create_timer(3.2, false).timeout
	if mine != _call or not _station.in_use():
		return
	_ringing.stop()
	_voice.speak("gym_reception/" + String(LINES[which][1]))
	fact("gym_phone")
