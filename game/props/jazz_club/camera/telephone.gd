class_name LullCameraPhone
extends Prop
## The studio's telephone, a house line. Whoever answers, answers. The front is +Z.

const NUMBERS: Array[Array] = [["Hat check", ["hat_check", "hat_check_2"]], ["The bar", ["bar", "bar_2"]], ["The band room", ["band_room"]], ["The time", ["time"]]]

var _station: PropStation
var _voice: Voice
var _receiver: Node3D
var _dial: Node3D
var _calls := [0, 0, 0, 0]
var _busy := false


func _ready() -> void:
	const BLACK := "#0e0d10 r0.18"
	var body := pivot(Vector3.ZERO)
	LullCameraKit.add(body, Shapes.prism(PackedVector2Array([Vector2(-0.095, 0), Vector2(0.095, 0), Vector2(0.09, 0.03), Vector2(0.03, 0.105), Vector2(0.0, 0.118), Vector2(-0.05, 0.118), Vector2(-0.085, 0.06)]), 0.16, Blocks.material(BLACK)), Vector3.ZERO, Vector3(0, -PI / 2.0, 0))
	for s: float in [-1.0, 1.0]:
		LullCameraKit.rod(body, [Vector3(s * 0.045, 0.1, -0.02), Vector3(s * 0.052, 0.145, -0.02)], 0.007, BLACK, 8)
		LullCameraKit.rod(body, [Vector3(s * 0.052, 0.14, -0.045), Vector3(s * 0.052, 0.147, -0.02), Vector3(s * 0.052, 0.14, 0.005)], 0.006, BLACK, 8)
	LullCameraKit.rod(body, [Vector3(-0.06, 0.02, -0.09), Vector3(-0.1, 0.004, -0.12), Vector3(-0.16, 0.004, -0.06), Vector3(-0.13, 0.004, 0.04), Vector3(-0.1, 0.05, 0.03), Vector3(-0.1, 0.14, -0.01)], 0.0032, "#3a2418 r0.95")
	LullCameraKit.merge(body)
	_dial = pivot(Vector3(0, 0.066, 0.063))
	_dial.rotation.x = -0.86
	lathe([Vector2(0, 0), Vector2(0.042, 0), Vector2(0.044, 0.004), Vector2(0.04, 0.008), Vector2(0, 0.008)], Vector3.ZERO, LullCameraKit.NICKEL, _dial).rotation.x = PI / 2.0
	for i: int in 10:
		var a := 0.9 + i * 0.5
		var hole := LullCameraKit.add(_dial, Blocks.cylinder_mesh(Vector3(0.013, 0.002, 0.013), "#e6dabd r0.6"), Vector3(sin(a) * 0.03, cos(a) * 0.03, 0.0082), Vector3(PI / 2.0, 0, 0))
		hole.name = "Hole%d" % i
		words(str((i + 1) % 10), 0.009, Vector3(sin(a) * 0.03, cos(a) * 0.03, 0.0095), Color("#1b1613"), "typed", _dial)
	_receiver = pivot(Vector3(0, 0.158, -0.02))
	tube([Vector3(-0.1, -0.016, 0), Vector3(-0.075, 0.012, 0), Vector3(0.0, 0.02, 0), Vector3(0.075, 0.012, 0), Vector3(0.1, -0.016, 0)], 0.013, BLACK, _receiver)
	for s: float in [-1.0, 1.0]:
		lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.032, 0.006), Vector2(0.024, 0.026), Vector2(0, 0.03)], Vector3(s * 0.098, -0.036, 0), BLACK, _receiver)
	_station = station("Pick up the telephone", "[1]-[4]  Call      [Esc]  Hang up", Vector3(0.24, 0.22, 0.24), Vector3(0, 0.1, 0), Vector3(0.0, 0.42, 0.42), Vector3(0, 0.09, 0))
	_station.began.connect(_lift)
	_station.finished.connect(_hang_up, CONNECT_DEFERRED)
	_station.pressed.connect(func(event: InputEvent) -> void: call_number(Captions.picked(event)))
	_voice = Voice.add_to(self, Vector3(0, 0.25, 0.1), -4.0)


func _lift() -> void:
	sound("phone_lift", Vector3(0, 0.15, 0), -8.0)
	create_tween().tween_property(_receiver, ^"position", Vector3(-0.17, 0.3, 0.12), 0.3).set_trans(Tween.TRANS_SINE)
	_busy = false
	_ask()


func _ask() -> void:
	if _station.in_use():
		Captions.offer(self, NUMBERS.map(func(number: Array) -> String: return number[0]))


func call_number(index: int) -> void:
	if index < 0 or index >= NUMBERS.size() or _busy or not _station.in_use():
		return
	_busy = true
	Captions.offer(self, [])
	var turn := create_tween()
	turn.tween_property(_dial, ^"rotation:z", -1.2 - index * 0.5, 0.35).set_trans(Tween.TRANS_SINE)
	turn.tween_property(_dial, ^"rotation:z", 0.0, 0.6)
	sound("office80_dial_tick", Vector3(0, 0.08, 0.05), -12.0)
	await get_tree().create_timer(1.0, false).timeout
	if _station.in_use():
		sound("hotel_ringback", Vector3(0, 0.25, 0.1), -14.0)
	await get_tree().create_timer(2.4, false).timeout
	if _station.in_use():
		var lines: Array = NUMBERS[index][1]
		_voice.speak("jazz_camera/" + String(lines[_calls[index] % lines.size()]))
		_calls[index] += 1
		await _voice.said
	_busy = false
	_ask()


func _hang_up() -> void:
	if not is_inside_tree():
		return
	_voice.quiet()
	Captions.offer(self, [])
	sound("phone_hang", Vector3(0, 0.15, 0), -8.0)
	create_tween().tween_property(_receiver, ^"position", Vector3(0, 0.158, -0.02), 0.3).set_trans(Tween.TRANS_SINE)
