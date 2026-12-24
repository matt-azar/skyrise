extends Prop
## The sales desk at Perchance: a phone that knows about the tags, a register,
## and a slice of mattress to press.

var _phone: Interactable
var _receiver: Node3D
var _bell: AudioStreamPlayer3D
var _voice: Voice
var _waiting := ""
var _drawer: Node3D
var _open := false
var _layers: Array[Node3D] = []
var _calls := 0


func _ready() -> void:
	add_to_group(&"mall_beds_phone")
	_receiver = pivot(Vector3(-0.72, 1.085, 0.02))
	rounded(Vector3(0.2, 0.035, 0.045), 0.015, Vector3.ZERO, "#d86c9c r0.35", _receiver)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.05, 0.04, 0.055), 0.018, Vector3(side * 0.08, -0.018, 0), "#d86c9c r0.35", _receiver)
	_bell = loop("loop_mall_beds_ring", Vector3(-0.72, 1.05, 0), -2.0, 26.0)
	_voice = Voice.add_to(self, Vector3(-0.72, 1.15, 0.1), -4.0)
	_phone = handle("Lift the phone", Vector3(0.28, 0.2, 0.26), Vector3(-0.72, 1.07, 0.02), _answer)
	_drawer = pivot(Vector3(0.62, 1.03, -0.02)) # It opens toward the staff.
	rounded(Vector3(0.34, 0.07, 0.3), 0.008, Vector3.ZERO, "#3a3d44 r0.4 m0.3", _drawer)
	var screen := words("GOOD NIGHT", 0.034, Vector3(0.62, 1.255, -0.092), Color("58e0d8"), "terminal")
	screen.rotation.y = PI
	handle("Ring the register", Vector3(0.38, 0.32, 0.3), Vector3(0.62, 1.15, 0), func(_player: Player) -> void:
		_open = not _open
		sound("mall_golf_register" if _open else "mall_beds_pillow", _drawer.position, -6.0)
		create_tween().tween_property(_drawer, "position:z", -0.2 if _open else -0.02, 0.16)
		screen.text = "0 DOWN" if _open else "GOOD NIGHT")
	handle("Ring for service", Vector3(0.1, 0.1, 0.1), Vector3(-0.28, 1.03, 0.14), func(_player: Player) -> void:
		sound("order_bell", Vector3(-0.28, 1.03, 0.14), -6.0)
		Captions.say(self, ["Somebody will be with you.", "Somebody is with you.", "Please lie down. Somebody will come."][_calls % 3])
		_calls += 1)
	# The slice: five layers, each with its own opinion of a finger.
	for i: int in 5:
		var layer := pivot(Vector3(0.12, 1.0 + i * 0.042, 0.06))
		rounded(Vector3(0.26, 0.038, 0.26), 0.008, Vector3(0, 0.02, 0), ["#8a5a3a r0.8", "#1f8a86 r0.6", "#e2bda4 r0.9", "#d86c9c r0.9", "#f6f0e6 r0.95"][i], layer)
		_layers.append(layer)
	handle("Press the mattress", Vector3(0.28, 0.26, 0.28), Vector3(0.12, 1.12, 0.06), func(_player: Player) -> void:
		sound("mall_beds_spring", Vector3(0.12, 1.1, 0.06), -4.0, randf_range(0.9, 1.15))
		for i: int in 5:
			var home := 1.0 + i * 0.042
			_layers[i].position.y = home - i * 0.017
			create_tween().tween_property(_layers[i], "position:y", home, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT))


## Rings until answered.
func ring(line: String) -> void:
	_waiting = line
	_bell.play()
	_phone.prompt = "Answer the phone"


func _answer(_player: Player) -> void:
	if _voice.is_speaking():
		_voice.quiet()
		_hang_up()
		return
	_bell.stop()
	sound("click", _receiver.position, -8.0)
	var lift := create_tween()
	lift.tween_property(_receiver, "position", Vector3(-0.72, 1.2, 0.1), 0.2)
	_phone.prompt = "Hang up"
	if _waiting.is_empty():
		_voice.speak("mall_golf/hold" if _calls % 2 == 0 else "mall_golf/hold_two")
		_calls += 1
	else:
		_voice.speak("mall_golf/" + _waiting)
		_waiting = ""
	await _voice.said
	_hang_up()


func _hang_up() -> void:
	_phone.prompt = "Lift the phone"
	create_tween().tween_property(_receiver, "position", Vector3(-0.72, 1.085, 0.02), 0.2)
