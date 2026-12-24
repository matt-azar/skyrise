extends Prop
## The arrivals bell. Every third ring is answered, from farther down than the
## building goes.

var rings := 0

var _bell: Node3D
var _turn: Tween


func _ready() -> void:
	remember()
	_bell = pivot(Vector3(0, 2.23, 0.24))
	lathe([Vector2(0.115, -0.2), Vector2(0.12, -0.195), Vector2(0.095, -0.15), Vector2(0.075, -0.07), Vector2(0.05, -0.025), Vector2(0, -0.015)], Vector3.ZERO, "hotel_brass", _bell)
	lathe([Vector2(0.109, -0.198), Vector2(0.088, -0.148), Vector2(0.068, -0.07), Vector2(0, -0.03)], Vector3.ZERO, "#5a4420 r0.6 m0.6", _bell)
	ball(0.018, Vector3(0, -0.2, 0), "#2a2a28 r0.4 m0.6", _bell)
	tube([Vector3(0, -0.21, 0), Vector3(0.004, -0.42, 0), Vector3(0, -0.72, 0)], 0.007, "#d8c8a0 r0.95", _bell)
	ball(0.022, Vector3(0, -0.74, 0), "#a5402c r0.9", _bell)
	handle("Ring the bell", Vector3(0.26, 0.86, 0.26), Vector3(0, 1.82, 0.24), func(_player: Player) -> void: ring()).name = "Rope"


func ring() -> void:
	rings += 1
	sound("security_gate_bell", _bell.position, -5.0)
	if _turn != null:
		_turn.kill()
	_turn = create_tween().set_trans(Tween.TRANS_SINE)
	for swing: float in [0.4, -0.3, 0.2, -0.12, 0.06, 0.0]:
		_turn.tween_property(_bell, "rotation:x", swing, 0.24)
	if rings % 3 == 0:
		await get_tree().create_timer(3.4, false).timeout
		if is_inside_tree():
			sound("hotel_bell_far", Vector3(0, -2, 0), -2.0, 0.8)
			Captions.say(self, "Another bell answers, a long way down.")


func capture() -> int:
	return rings


func restore(state: Variant) -> void:
	rings = int(state)
