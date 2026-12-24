extends Prop
## A weighing scale. It is polite about it.

const DIAL := Vector3(0, 1.335, -0.088)

var _needle: Node3D
var _times := 0


func _ready() -> void:
	for i: int in 24:
		var turn := TAU * i / 24.0
		box(Vector3(0.004, 0.022 if i % 6 == 0 else 0.012, 0.002), DIAL + Vector3(sin(turn), cos(turn), 0) * 0.13, "#1c1a18 r0.4").rotation.z = -turn
	words("WEIGHT", 0.02, DIAL + Vector3(0, -0.05, 0.001), Color("1c1a18"), "sign")
	_needle = pivot(DIAL + Vector3(0, 0, 0.004))
	box(Vector3(0.005, 0.12, 0.002), Vector3(0, 0.045, 0), "#a5402c r0.4", _needle)
	handle("Step on the scale", Vector3(0.4, 0.5, 0.4), Vector3(0, 1.2, -0.05), func(_player: Player) -> void: _weigh())


func _weigh() -> void:
	sound("office80_scale", Vector3(0, 0.1, 0), -8.0)
	Captions.say(self, ["Just right.", "The same as last time. How nice.", "One visitor, exactly.", "A little lighter than you came in."][_times % 4])
	_times += 1
	var swing := create_tween().set_trans(Tween.TRANS_SINE)
	for turn: float in [-3.1, -2.0, -2.7, -2.3, -2.45]:
		swing.tween_property(_needle, "rotation:z", turn, 0.28)
	swing.tween_interval(1.6)
	swing.tween_property(_needle, "rotation:z", 0.0, 0.5)
