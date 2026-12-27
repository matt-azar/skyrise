extends Prop
## A weighing scale. Each mark on the dial is 10 pounds.

const FULL := 240.0
const DIAL := Vector3(0, 1.216, -0.087)

var _needle: Node3D


func _ready() -> void:
	for i: int in 24:
		var turn := TAU * i / 24.0
		box(Vector3(0.004, 0.022 if i % 6 == 0 else 0.012, 0.002), DIAL + Vector3(sin(turn), cos(turn), 0) * 0.13, "#1c1a18 r0.4").rotation.z = -turn
	for i: int in 4:
		var turn := TAU * i / 4.0
		words(str(i * 60), 0.02, DIAL + Vector3(sin(turn), cos(turn), 0) * 0.1 + Vector3(0, 0, 0.001), Color("1c1a18"), "sign")
	words("WEIGHT", 0.02, DIAL + Vector3(0, -0.045, 0.001), Color("1c1a18"), "sign")
	_needle = pivot(DIAL + Vector3(0, 0, 0.004))
	box(Vector3(0.005, 0.12, 0.002), Vector3(0, 0.045, 0), "#a5402c r0.4", _needle)
	handle("Step on the scale", Vector3(0.4, 0.5, 0.4), Vector3(0, 1.2, -0.05), func(_player: Player) -> void: _weigh())


func _weigh() -> void:
	sound("office80_scale", Vector3(0, 0.1, 0), -8.0)
	var swing := create_tween().set_trans(Tween.TRANS_SINE)
	for past: float in [26.0, -18.0, 10.0, -5.0, 0.0]:
		swing.tween_property(_needle, "rotation:z", -TAU * (Player.POUNDS + past) / FULL, 0.28)
	swing.tween_callback(func() -> void: Captions.say(self, "%d pounds." % Player.POUNDS))
	swing.tween_interval(1.6)
	swing.tween_property(_needle, "rotation:z", 0.0, 0.5)
