class_name HauntedTradePhone
extends HauntedProp
## A candlestick telephone on the order desk, with four places to call. Now and
## then it rings. The caller is at +Z.

const NUMBERS: Array[Array] = [["The order desk", ["phone_order", "phone_order_2"]], ["Evergreen Hill Cemetery", ["phone_cemetery", "phone_cemetery_2"]], ["Doyle's Stable", ["phone_stable", "phone_stable_2"]], ["Yourself", ["phone_you"]]]
const RINGS := 5

var is_ringing := false

var _station: PropStation
var _voice: Voice
var _receiver: Node3D
var _calls := [0, 0, 0, 0]
var _left := 0
var _busy := false
var _rung := false


func _ready() -> void:
	var black := "#100f10 r0.2"
	lathe([Vector2(0, 0), Vector2(0.065, 0), Vector2(0.068, 0.012), Vector2(0.05, 0.03), Vector2(0.018, 0.045), Vector2(0.013, 0.08), Vector2(0.013, 0.2), Vector2(0.02, 0.215), Vector2(0.02, 0.24), Vector2(0, 0.245)], Vector3.ZERO, black)
	lathe([Vector2(0.012, 0), Vector2(0.014, 0.02), Vector2(0.034, 0.055), Vector2(0.03, 0.055), Vector2(0.008, 0.02)], Vector3(0, 0.235, 0.015), black).rotation.x = 1.3
	tube([Vector3(-0.012, 0.2, 0), Vector3(-0.05, 0.205, 0), Vector3(-0.06, 0.225, 0)], 0.004, "haunted_brass")
	_receiver = pivot(Vector3(-0.055, 0.21, 0))
	lathe([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.03, 0.01), Vector2(0.016, 0.035), Vector2(0.014, 0.09), Vector2(0.018, 0.12), Vector2(0, 0.125)], Vector3(0, -0.07, 0.012), black, _receiver)
	tube([Vector3(0, 0.01, -0.06), Vector3(0.07, 0.004, -0.1), Vector3(0.02, 0.004, -0.12), Vector3(-0.06, 0.004, -0.1), Vector3(-0.055, 0.12, -0.01)], 0.003, "#2a1c14 r0.95")
	_station = station("Pick up the telephone", "[1]-[4]  Ask for a number      [Esc]  Hang up", Vector3(0.2, 0.3, 0.2), Vector3(0, 0.14, 0), Vector3(0.05, 0.42, 0.42), Vector3(0, 0.2, 0))
	_station.began.connect(_lift)
	_station.finished.connect(_hang_up, CONNECT_DEFERRED)
	_station.pressed.connect(func(event: InputEvent) -> void: call_number(Captions.picked(event)))
	_voice = Voice.add_to(self, Vector3(0, 0.3, 0.1))
	var wait := Timer.new()
	wait.wait_time = 20.0
	wait.autostart = true
	wait.timeout.connect(_maybe_ring)
	add_child(wait)


func _maybe_ring() -> void:
	var house := HauntedHouse.of(self)
	if _rung or house == null or not house.is_restless() or house.player_place() != "showroom" or house.player().station != null:
		return
	_rung = true
	is_ringing = true
	_left = RINGS
	_station.prompt = "Answer the telephone"
	_ring()


func _ring() -> void:
	if not is_ringing or _left <= 0:
		is_ringing = false
		_station.prompt = "Pick up the telephone"
		return
	_left -= 1
	sound("hotel_ring", Vector3(0, 0.1, 0), -5.0, 0.86)
	get_tree().create_timer(3.4).timeout.connect(_ring)


func _lift() -> void:
	_busy = false
	sound("phone_lift", Vector3(0, 0.2, 0), -10.0)
	create_tween().tween_property(_receiver, ^"position", Vector3(-0.16, 0.36, 0.2), 0.35).set_trans(Tween.TRANS_SINE)
	if is_ringing:
		is_ringing = false
		_busy = true
		_station.prompt = "Pick up the telephone"
		_voice.speak("haunted_trade/phone_you")
		await _voice.said
		_busy = false
	if _station.in_use():
		Captions.offer(self, NUMBERS.map(func(number: Array) -> String: return number[0]))


func call_number(index: int) -> void:
	if index < 0 or index >= NUMBERS.size() or _busy:
		return
	_busy = true
	Captions.offer(self, [])
	sound("hotel_ringback", Vector3(0, 0.3, 0.1), -14.0)
	await get_tree().create_timer(2.6).timeout
	if _station.in_use():
		var lines: Array = NUMBERS[index][1]
		_voice.speak("haunted_trade/" + String(lines[_calls[index] % lines.size()]))
		_calls[index] += 1
		await _voice.said
	_busy = false
	if _station.in_use():
		Captions.offer(self, NUMBERS.map(func(number: Array) -> String: return number[0]))


func _hang_up() -> void:
	if not is_inside_tree():
		return
	_voice.quiet()
	sound("phone_hang", Vector3(0, 0.2, 0), -10.0)
	create_tween().tween_property(_receiver, ^"position", Vector3(-0.055, 0.21, 0), 0.3).set_trans(Tween.TRANS_SINE)
