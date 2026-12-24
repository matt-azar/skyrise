extends Prop
## Four cordless phones on show. One rings now and then. Any number can be
## dialed, and the ones on the posters are answered.

const Squash := preload("res://game/props/mall/west16/squash.gd")
const RINGS := 4
const LINES: Array[String] = ["phone_1", "phone_2", "phone_3", "phone_4", "phone_5"]
const LONG := 7

var ringing := false

var _station: PropStation
var _screen: Label3D
var _voice: Voice
var _light: MeshInstance3D
var _handset: Node3D
var _digits := ""
var _line := 0
var _until := 9.0 # Seconds beside the phones before the first call.
var _left := 0
var _calling := 0 # Counts calls, so that an old one stops.


func _ready() -> void:
	_handset = pivot(Vector3(0.27, 0.93, 0.02))
	_handset.rotation.x = -0.24
	rounded(Vector3(0.062, 0.22, 0.035), 0.012, Vector3(0, 0.11, 0), "#e8e4da r0.4", _handset)
	cylinder(0.007, 0.16, Vector3(-0.021, 0.29, -0.004), "#26282e r0.4", _handset)
	box(Vector3(0.044, 0.026, 0.003), Vector3(0, 0.172, 0.0175), "#24382c r0.2", _handset)
	for i: int in 12:
		box(Vector3(0.011, 0.009, 0.004), Vector3((i % 3 - 1) * 0.015, 0.135 - i / 3 * 0.0155, 0.018), "#4a2246 r0.5", _handset)
	Squash.parts(_handset)
	_screen = words("", 0.011, Vector3(0, 0.172, 0.0195), Color("a0ffb8"), "terminal", _handset)
	_light = box(Vector3(0.012, 0.008, 0.006), Vector3(0, 0.198, 0.018), "#ff3030 g3", _handset)
	_light.hide()
	_voice = Voice.add_to(self, Vector3(0.27, 1.1, 0.1), -4.0)
	_voice.earshot = 6.0
	_station = station("Pick up a phone", "[0] to [9]  Dial      [Space]  Hang up      [Esc]  Put it back", Vector3(0.8, 0.36, 0.2), Vector3(0.0, 1.05, 0.06), Vector3(0.27, 1.2, 0.36), Vector3(0.27, 1.06, 0.02))
	_station.pressed.connect(_on_key)
	_station.began.connect(_pick_up)
	_station.finished.connect(_hang_up)


func dial(number: String) -> void:
	_calling += 1
	var call_now := _calling
	for i: int in 2:
		sound("mall_phone_ring", Vector3(0.27, 1.1, 0.1), -26.0, 0.9)
		await get_tree().create_timer(1.7, false).timeout
		if call_now != _calling or not is_inside_tree():
			return
	match number:
		"5550116":
			_voice.speak("mall_west16/time")
		"5550133":
			_voice.speak("mall_west16/pickup")
		"5550187":
			_voice.speak("mall_west16/request")
			var deck := get_tree().get_first_node_in_group(&"mall_records_deck")
			if deck != null:
				deck.call(&"request")
		"5550157":
			_voice.speak("mall_west16/order")
		_:
			if number.begins_with("555"):
				_voice.speak("mall_west16/wrong_1" if int(number) % 2 == 0 else "mall_west16/wrong_2")
			else:
				sound("mall_phone_busy", Vector3(0.27, 1.1, 0.1), -16.0)


func _on_key(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire"):
		_hang_up()
		_screen.text = "READY"
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var digit := -1
	if key.physical_keycode >= KEY_0 and key.physical_keycode <= KEY_9:
		digit = key.physical_keycode - KEY_0
	elif key.physical_keycode >= KEY_KP_0 and key.physical_keycode <= KEY_KP_9:
		digit = key.physical_keycode - KEY_KP_0
	if digit < 0 or _digits.length() >= LONG:
		return
	_voice.quiet()
	sound("mall_dial_%d" % digit, Vector3(0.27, 1.1, 0.1), -14.0)
	_digits += str(digit)
	_screen.text = _digits if _digits.length() < 4 else _digits.left(3) + "-" + _digits.substr(3)
	if _digits.length() == LONG:
		dial(_digits)


func _pick_up() -> void:
	_digits = ""
	_screen.text = "READY"
	if ringing:
		_stop_ringing()
		_screen.text = "INCOMING"
		_digits = "-------"
		_voice.speak("mall_west16/" + LINES[_line])
		_line = (_line + 1) % LINES.size()
	else:
		sound("mall_key", Vector3(0.27, 1.1, 0.1), -12.0)


func _hang_up() -> void:
	_calling += 1
	_digits = ""
	_voice.quiet()
	_screen.text = ""


func _stop_ringing() -> void:
	ringing = false
	_light.hide()
	_until = randf_range(70.0, 140.0)


func _process(delta: float) -> void:
	_until -= delta
	if _until > 0.0 or _station.in_use():
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null or player.global_position.distance_to(global_position) > 9.0:
		_until = 3.0
		return
	if not ringing:
		ringing = true
		_left = RINGS
	if _left == 0:
		_stop_ringing()
		return
	_left -= 1
	_until = 3.0
	_light.show()
	sound("mall_phone_ring", Vector3(0.27, 1.1, 0.1), -5.0)
	get_tree().create_timer(1.6, false).timeout.connect(_light.hide)
