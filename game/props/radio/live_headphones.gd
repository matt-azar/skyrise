extends Prop
## Headphones on their hooks. Each one plays a bit of talkback from the session.

const LINES := 4

var _pairs: Array[Node3D] = []
var _next := 0
var _voice: Voice
var _lifted: Node3D


func _ready() -> void:
	remember()
	for i: int in 4:
		var pair := pivot(Vector3(-0.42 + i * 0.28, 0.17, 0.075))
		var band: Array[Vector3] = []
		for step: int in 13:
			var angle := PI * step / 12.0
			band.append(Vector3(cos(angle) * 0.075, -0.075 + sin(angle) * 0.085, 0))
		tube(band, 0.006, "#1c1a18 r0.6", pair)
		for side: float in [-1.0, 1.0]:
			var cup := cylinder(0.038, 0.026, Vector3(side * 0.074, -0.1, 0), ["#b8532a r0.5", "#1f4a4c r0.5", "#e8dcc0 r0.5", "#b8532a r0.5"][i], pair)
			cup.rotation.z = PI / 2.0
			var pad := cylinder(0.036, 0.016, Vector3(side * 0.056, -0.1, 0), "#17130f r0.9", pair)
			pad.rotation.z = PI / 2.0
		var cord: Array[Vector3] = [Vector3(0.076, -0.135, 0), Vector3(0.07, -0.28, 0.01), Vector3(0.02, -0.36, 0.015), Vector3(-0.03, -0.3, 0.01), Vector3(-0.05, -0.2, 0.0)]
		tube(cord, 0.0025, "#1c1a18 r0.7", pair)
		_pairs.append(pair)
		handle("Listen", Vector3(0.24, 0.32, 0.14), pair.position + Vector3(0, -0.09, 0.02), _listen.bind(pair))
	_voice = Voice.add_to(self, Vector3(0, 0.1, 0.2), -8.0)
	_voice.earshot = 3.0
	_voice.said.connect(func(_id: String) -> void: _hang_up())


func capture() -> Variant:
	return _next


func restore(state: Variant) -> void:
	_next = int(state)


func _listen(_player: Player, pair: Node3D) -> void:
	if _voice.is_speaking():
		_voice.quiet()
		var same := _lifted == pair
		_hang_up()
		if same:
			return
	_lifted = pair
	sound("radio_handset", pair.position, -16.0, 1.3)
	create_tween().tween_property(pair, "position", Vector3(pair.position.x, 0.2, 0.2), 0.3).set_trans(Tween.TRANS_SINE)
	_voice.speak("radio_lobby/phones_%d" % (_next % LINES + 1))
	_next += 1


func _hang_up() -> void:
	if _lifted != null and is_inside_tree():
		create_tween().tween_property(_lifted, "position", Vector3(_lifted.position.x, 0.17, 0.075), 0.3).set_trans(Tween.TRANS_SINE)
	_lifted = null
