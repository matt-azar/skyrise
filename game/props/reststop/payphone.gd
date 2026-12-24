extends Prop
## The telephone in the booth. A quarter, four digits from the book, and the
## quarter always comes back.

const NUMBERS: Dictionary[String, Array] = {
	"7211": ["phone_time"], "7272": ["phone_road"], "7240": ["phone_weather"], "7266": ["phone_pizza_1", "phone_pizza_2"],
	"7230": ["phone_story_1", "phone_story_2", "phone_story_3"], "7204": ["phone_204"], "7201": [], "7200": ["busy"]}
const FACE := Vector3(0, 1.32, 0.13)
const EAR := Transform3D(Basis(Vector3(0.2, 0.95, 0.2), Vector3(-0.95, 0.24, -0.2), Vector3(-0.24, -0.15, 0.96)), Vector3(0.24, 1.42, 0.36))
const REST := Vector3(-0.13, 1.3, 0.13)
const DIAL_SECONDS := 1.0

var digits := ""
var lifted := false

var _station: PropStation
var _handset: Node3D
var _line: AudioStreamPlayer3D
var _voice: Voice
var _shown: Label3D
var _paid := false
var _calls: Dictionary[String, int] = {}
var _since := 0.0
var _visit := 0
var _cord: MeshInstance3D
var _shape: ImmediateMesh


func _ready() -> void:
	remember()
	_handset = pivot(REST)
	for y: float in [-0.085, 0.085]:
		rounded(Vector3(0.05, 0.05, 0.05), 0.018, Vector3(0, y, 0.005), "#0e1213 r0.3", _handset)
	rounded(Vector3(0.032, 0.17, 0.03), 0.012, Vector3(0, 0, 0.022), "#0e1213 r0.3", _handset)
	for i: int in 12:
		var at := FACE + Vector3(0.02 + (i % 3) * 0.036, 0.035 - (i / 3) * 0.034, 0)
		rounded(Vector3(0.028, 0.026, 0.012), 0.004, at, "#cdd4d4 r0.3 m0.7")
		words("123456789*0#"[i], 0.016, at + Vector3(0, 0, 0.0075), Color(0.05, 0.08, 0.09), "sign")
	_shown = words("", 0.022, Vector3(0.056, 1.42, 0.137), Color("ff8a40"), "terminal")
	_shape = ImmediateMesh.new()
	_cord = part(_shape, Vector3.ZERO)
	_cord.custom_aabb = AABB(Vector3(-0.5, 0.7, -0.2), Vector3(1.2, 1.0, 1.0))
	_line = loop("loop_phone_dial", FACE, -20.0, 3.0)
	_voice = Voice.add_to(self, FACE, -6.0)
	_voice.earshot = 2.5
	_station = station("Use the telephone", "", Vector3(0.44, 0.7, 0.16), Vector3(0, 1.32, 0.12), Vector3(0.02, 1.42, 0.6), Vector3(0.02, 1.33, 0.12))
	_station.began.connect(_lift)
	_station.finished.connect(_hang_up)
	_station.pressed.connect(_on_pressed)
	_draw_cord()


func capture() -> Variant:
	return _calls


func restore(state: Variant) -> void:
	for number: String in state:
		_calls[number] = int(state[number])


func _lift() -> void:
	lifted = true
	digits = ""
	_visit += 1
	sound("reststop_receiver", REST, -8.0)
	_move(EAR)
	_play("loop_phone_dial")
	_paid = false
	_say("25¢")
	_station.say_hint("[Space]  Quarter (%d)      [Esc]  Hang up" % RestStop.of(self).quarters())


func _hang_up() -> void:
	if not is_inside_tree():
		return
	lifted = false
	_visit += 1
	_line.stop()
	_voice.stop()
	_voice.line = ""
	_say("")
	sound("reststop_receiver", REST, -7.0, 0.85)
	_move(Transform3D(Basis.IDENTITY, REST))
	if _paid:
		_paid = false
		RestStop.of(self).give_quarters(1)
		sound("reststop_coin", Vector3(0, 1.05, 0.12), -8.0, 0.8)
		Captions.say(self, "The quarter comes back.")


func _on_pressed(event: InputEvent) -> void:
	if not _paid:
		if event.is_action_pressed(&"fire"):
			if RestStop.of(self).pay(self):
				_paid = true
				_say("DIAL")
				_station.say_hint("[0]-[9]  Dial      [Esc]  Hang up")
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	if code >= KEY_0 and code <= KEY_9:
		dial(str(code - KEY_0))
	elif code >= KEY_KP_0 and code <= KEY_KP_9:
		dial(str(code - KEY_KP_0))


func dial(digit: String) -> void:
	if digits.length() >= 4:
		return
	digits += digit
	_line.stop()
	sound("reststop_tone_" + digit, FACE, -14.0)
	_say(digits)
	if digits.length() == 4:
		_connect(_visit)


func _connect(visit: int) -> void:
	await get_tree().create_timer(0.7, false).timeout
	if visit != _visit:
		return
	var lines: Array = NUMBERS.get(digits, ["phone_wrong"])
	if lines == ["busy"]:
		_play("loop_phone_busy")
		Captions.say(self, "Busy. It is this telephone.")
		return
	_play("loop_phone_ringback")
	await get_tree().create_timer(4.4 if not lines.is_empty() else 9.0, false).timeout
	if visit != _visit:
		return
	if lines.is_empty(): # The motel's desk.
		Captions.say(self, "You can hear it ringing, in the office, over there.")
		return
	_line.stop()
	sound("reststop_receiver", FACE, -16.0, 1.2)
	var times := int(_calls.get(digits, 0))
	_calls[digits] = times + 1
	await get_tree().create_timer(0.5, false).timeout
	if visit == _visit:
		_voice.speak("reststop/" + String(lines[times % lines.size()]))
		fact("reststop_call_" + digits)


func _play(id: String) -> void:
	_line.stream = Sounds.stream(id)
	_line.play()


func _say(text: String) -> void:
	_shown.text = text


func _move(to: Transform3D) -> void:
	var from := _handset.transform.orthonormalized()
	to = to.orthonormalized()
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(share: float) -> void:
		_handset.transform = from.interpolate_with(to, share)
		_draw_cord(), 0.0, 1.0, 0.35)


## A steel cord that hangs from the box to the handset.
func _draw_cord() -> void:
	var from := Vector3(-0.12, 1.1, 0.12)
	var to := _handset.transform * Vector3(0, -0.1, 0.01)
	var low := (from + to) / 2.0 + Vector3(0, -0.34, 0.06)
	var points: Array[Vector3] = []
	for i: int in 13:
		var t := i / 12.0
		points.append(from.lerp(low, t).lerp(low.lerp(to, t), t))
	_shape.clear_surfaces()
	_shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES, Blocks.material("chrome"))
	for i: int in 12:
		var way := (points[i + 1] - points[i]).normalized()
		var side := way.cross(Vector3(0.3, 0.1, 0.9)).normalized()
		var up := side.cross(way)
		for j: int in 5:
			for corner: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				var out := side * cos(TAU * int(corner[1]) / 5.0) + up * sin(TAU * int(corner[1]) / 5.0)
				_shape.surface_set_normal(out)
				_shape.surface_add_vertex(points[corner[0]] + out * 0.005)
	_shape.surface_end()
