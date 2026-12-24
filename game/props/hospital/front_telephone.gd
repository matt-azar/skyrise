class_name HospitalFrontTelephone
extends Prop
## The house telephone in the lobby. One turn of the dial reaches anybody.

const CRADLE := Vector3(-0.155, 0.23, 0.07)
const EAR := Transform3D(Basis(Vector3.BACK, 0.35), Vector3(-0.25, 0.36, 0.38))
const DIAL := Vector3(0.0, 0.29, 0.106)
const APART := 28.0 ## Degrees between two holes.

var lifted := false

var _station: PropStation
var _handset: Node3D
var _wheel: Node3D
var _line: AudioStreamPlayer3D
var _voice: Voice
var _cord: MeshInstance3D
var _cords: Array[Mesh] = []
var _visit := 0
var _dialing := false
var _calls: Dictionary[String, int] = {}


func _ready() -> void:
	_handset = pivot(CRADLE)
	var made := BowlingAssembly.new()
	made.tube([Vector3(0, -0.07, 0), Vector3(0.0, -0.05, 0.022), Vector3(0, 0, 0.03), Vector3(0, 0.05, 0.022), Vector3(0, 0.07, 0)], 0.012, HospitalFront.BLACK, 10)
	for side: float in [-1.0, 1.0]:
		made.lathe([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.027, 0.01), Vector2(0.018, 0.03), Vector2(0, 0.034)], Vector3(0, side * 0.078, -0.016), HospitalFront.BLACK, Vector3(90, 0, 0), 16)
	HospitalFront.still(_handset, made)
	made = BowlingAssembly.new()
	made.tube([Vector3(-0.11, 0.33, 0.05), Vector3(-0.155, 0.325, 0.055), Vector3(-0.155, 0.322, 0.085)], 0.006, HospitalFront.STEEL)
	made.cylinder(0.072, 0.012, DIAL - Vector3(0, 0, 0.004), HospitalFront.BLACK, Vector3(90, 0, 0), 32)
	made.cylinder(0.064, 0.002, DIAL + Vector3(0, 0, 0.003), HospitalFront.ENAMEL, Vector3(90, 0, 0), 32)
	for i: int in 10:
		made.text(str((i + 1) % 10), 0.022, DIAL + _hole(i, 0.049) + Vector3(0, -0.008, 0.0045), "#17307f r0.6", "sign")
	made.tube([DIAL + Vector3(0.045, -0.05, 0.004), DIAL + Vector3(0.04, -0.042, 0.02)], 0.003, HospitalFront.STEEL)
	made.rounded(Vector3(0.18, 0.1, 0.002), 0.0008, Vector3(0, 0.08, 0.1045), HospitalFront.PAPER)
	HospitalFront.still(self, made)
	var card: Array = HospitalFront.data().phone_card
	for column: int in 2:
		var list := words("\n".join(PackedStringArray(card.slice(column * 5, column * 5 + 5))), 0.0135, Vector3(-0.084 + column * 0.094, 0.08, 0.1062), Color("2a2622"), "typed")
		list.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		list.line_spacing = -3.0
	_wheel = pivot(DIAL + Vector3(0, 0, 0.011))
	made = BowlingAssembly.new()
	made.lathe([Vector2(0.058, 0), Vector2(0.063, 0.002), Vector2(0.058, 0.004)], Vector3(0, 0, -0.002), HospitalFront.STEEL, Vector3(90, 0, 0), 32)
	made.cylinder(0.03, 0.004, Vector3.ZERO, HospitalFront.STEEL, Vector3(90, 0, 0), 28)
	made.cylinder(0.022, 0.0044, Vector3.ZERO, HospitalFront.COBALT, Vector3(90, 0, 0), 24)
	for i: int in 11:
		var turn := deg_to_rad(_angle(i) - APART / 2.0)
		made.box(Vector3(0.007, 0.034, 0.003), Vector3(cos(turn), sin(turn), 0) * 0.046, HospitalFront.STEEL, Vector3(0, 0, rad_to_deg(turn) - 90.0))
	HospitalFront.still(_wheel, made)
	for from: Vector3 in [CRADLE, EAR.origin]:
		var path: Array[Vector3] = []
		var end := from + Vector3(0, -0.1, 0)
		for i: int in 11:
			var t := i / 10.0
			path.append(Vector3(-0.07, 0.03, 0.07).lerp(end, t) + Vector3(-0.02, -0.17, 0.05) * sin(PI * t))
		_cords.append(Shapes.tube(PackedVector3Array(path), 0.0045, Blocks.material(HospitalFront.BLACK), 6))
	_cord = part(_cords[0], Vector3.ZERO)
	_line = loop("loop_phone_dial", DIAL, -20.0, 3.0)
	_voice = Voice.add_to(self, DIAL, -6.0)
	_voice.earshot = 2.5
	_station = station("Use the telephone", "[0] - [9]  Dial      [Esc]  Hang up", Vector3(0.36, 0.44, 0.16), Vector3(-0.02, 0.21, 0.08), Vector3(0.0, 0.3, 0.52), Vector3(-0.01, 0.2, 0.05))
	_station.began.connect(_lift)
	_station.finished.connect(_hang_up)
	_station.pressed.connect(_on_pressed)


func _lift() -> void:
	lifted = true
	_visit += 1
	sound("hotel_receiver_up", CRADLE, -8.0)
	_move(EAR, 1)
	_play("loop_phone_dial")


func _hang_up() -> void:
	if not is_inside_tree():
		return
	lifted = false
	_visit += 1
	_line.stop()
	_voice.quiet()
	sound("hotel_receiver_down", CRADLE, -7.0)
	_move(Transform3D(Basis.IDENTITY, CRADLE), 0)


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	if code >= KEY_0 and code <= KEY_9:
		dial(code - KEY_0)
	elif code >= KEY_KP_0 and code <= KEY_KP_9:
		dial(code - KEY_KP_0)


func dial(digit: int) -> void:
	if _dialing or not lifted:
		return
	_dialing = true
	_visit += 1
	var visit := _visit
	_line.stop()
	_voice.quiet()
	var far := deg_to_rad(_angle((digit + 9) % 10) + 48.0)
	sound("hotel_dial", DIAL, -10.0)
	var turn := create_tween().set_trans(Tween.TRANS_SINE)
	turn.tween_property(_wheel, "rotation:z", -far, 0.18 + far * 0.07)
	turn.tween_property(_wheel, "rotation:z", 0.0, 0.2 + far * 0.13).set_trans(Tween.TRANS_LINEAR)
	await turn.finished
	_dialing = false
	if visit != _visit:
		return
	_play("loop_phone_ringback")
	await get_tree().create_timer(3.2, false).timeout
	if visit != _visit:
		return
	_line.stop()
	sound("hotel_receiver_up", DIAL, -18.0, 1.2)
	var lines: Array = HospitalFront.data().phone[str(digit)]
	var times := int(_calls.get(str(digit), 0))
	_calls[str(digit)] = times + 1
	await get_tree().create_timer(0.4, false).timeout
	if visit != _visit:
		return
	_voice.speak("hospital_front/" + String(lines[times % lines.size()]))
	fact("hospital_front_call_%d" % digit)
	var hospital := Hospital.of(self)
	if _calls.size() == 10 and hospital != null:
		hospital.remark("Telephoned everybody. They were all very nice.")


func _play(id: String) -> void:
	_line.stream = Sounds.stream(id)
	_line.play()


## Where a digit's hole is, in degrees: 1 at the upper right, round to 0.
func _angle(i: int) -> float:
	return 62.0 + i * APART


func _hole(i: int, radius: float) -> Vector3:
	var turn := deg_to_rad(_angle(i))
	return Vector3(cos(turn), sin(turn), 0) * radius


func _move(to: Transform3D, cord: int) -> void:
	var from := _handset.transform
	_cord.mesh = _cords[cord]
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(share: float) -> void:
		_handset.transform = from.interpolate_with(to, share), 0.0, 1.0, 0.3)
