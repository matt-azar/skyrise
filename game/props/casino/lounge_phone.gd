extends Prop
## The telephone in the lounge's booth. The card beside it has four numbers, and somebody
## picks up at every one.

const NUMBERS: Array[String] = ["The front desk", "Time and temperature", "The comet line", "The number scratched in the paint"]
const LINES: Array[String] = ["desk", "time", "comet", "ivy"]

var calls: Array[int] = [0, 0, 0, 0]

var _station: PropStation
var _receiver: Node3D
var _dial: Node3D
var _hum: AudioStreamPlayer3D
var _voice: Voice
var _call := 0


func _ready() -> void:
	remember()
	words("TELEPHONE", 0.13, Vector3(0, 1.02, 0.883), Color("7c1e26"), "sign") # Over the door.
	_receiver = pivot(Vector3(-0.13, 0.1, 0.07))
	tube([Vector3(0, -0.09, 0), Vector3(0, -0.05, 0.022), Vector3(0, 0.05, 0.022), Vector3(0, 0.09, 0)], 0.012, "#17130f r0.25", _receiver)
	for side: float in [-1.0, 1.0]:
		ball(0.024, Vector3(0, 0.09 * side, 0.0), "#17130f r0.25", _receiver)
	lamp(Vector3(0, 0.85, 0.35), Color("ffd9a0"), 0.5, 1.7)
	_dial = pivot(Vector3(0.0, 0.12, 0.074))
	var wheel := lathe([Vector2(0.03, 0), Vector2(0.048, 0), Vector2(0.048, 0.004), Vector2(0.03, 0.005)], Vector3.ZERO, "chrome", _dial)
	wheel.rotation.x = PI / 2.0
	for i: int in 10:
		var way := deg_to_rad(60.0 + i * 30.0)
		var hole := cylinder(0.0065, 0.006, Vector3(cos(way), sin(way), 0) * 0.039 + Vector3(0, 0, 0.002), "#17130f r0.4", _dial)
		hole.rotation.x = PI / 2.0
	_station = station("Use the telephone", "", Vector3(0.36, 0.42, 0.16), Vector3(0, 0.12, 0.05), Vector3(0.02, 0.16, 0.62), Vector3(0.0, 0.1, 0))
	_station.field_of_view = 55.0
	_station.began.connect(_lift)
	_station.finished.connect(_hang_up)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"extra"):
			_station.leave()
		elif Captions.picked(event) in range(4):
			dial(Captions.picked(event)))
	_hum = loop("loop_bowling_bar_dial_tone", Vector3(0, 0.1, 0.3), -18.0, 3.0)
	_voice = Voice.add_to(self, Vector3(0, 0.15, 0.4), -2.0)


func capture() -> Variant:
	return {"calls": calls}


func restore(state: Variant) -> void:
	var old: Array = state.get("calls", calls)
	for i: int in 4:
		calls[i] = int(old[i])


func _lift() -> void:
	sound("bowling_bar_receiver", Vector3(-0.1, 0.1, 0.1), -6.0)
	_receiver.position = Vector3(-0.15, 0.13, 0.3)
	_receiver.rotation = Vector3(0.2, 0.5, 0.15)
	_hum.play()
	_station.say_hint("[1] to [4]  Dial   [Q]  Hang up")
	Captions.offer(self, NUMBERS)


func _hang_up() -> void:
	if not _voice.is_inside_tree(): # The floor is going.
		return
	_call += 1
	_hum.stop()
	_voice.quiet()
	Captions.hush(self)
	_receiver.position = Vector3(-0.13, 0.1, 0.07)
	_receiver.rotation = Vector3.ZERO
	sound("bowling_bar_receiver", Vector3(-0.1, 0.1, 0.1), -6.0, 0.9)


func dial(which: int) -> void:
	_call += 1
	var call := _call
	_hum.stop()
	_voice.quiet()
	Captions.offer(self, [])
	sound("casino_lounge_dialing", Vector3(0, 0.12, 0.08), -4.0)
	var turn := create_tween()
	turn.tween_property(_dial, "rotation:z", -3.6, 0.32)
	turn.tween_property(_dial, "rotation:z", 0.0, 0.78)
	await get_tree().create_timer(1.3, false).timeout
	if call != _call:
		return
	sound("hotel_ringback", Vector3(0, 0.1, 0.3), -10.0)
	await get_tree().create_timer(2.4, false).timeout
	if call != _call:
		return
	calls[which] += 1
	_voice.speak("casino_lounge/phone_%s_%d" % [LINES[which], 1 if calls[which] % 2 == 1 else 2])
	await get_tree().create_timer(3.0, false).timeout
	if call == _call:
		Captions.offer(self, NUMBERS)
