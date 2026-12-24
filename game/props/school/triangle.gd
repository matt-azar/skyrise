extends Prop
## A triangle hanging from a hook, and a recorder in the cup beside it.

var _swing: Node3D


func _ready() -> void:
	_swing = pivot(Vector3(0, 0.0, 0.06))
	tube([Vector3(0.02, -0.29, 0), Vector3(0.105, -0.29, 0), Vector3(0, -0.11, 0), Vector3(-0.105, -0.29, 0), Vector3(-0.02, -0.29, 0)], 0.005, SchoolKit.CHROME, _swing)
	tube([Vector3(0, 0, 0), Vector3(0, -0.11, 0)], 0.0015, "#d8cfb4 r0.9", _swing)
	box(Vector3(0.05, 0.05, 0.012), Vector3(0, 0, 0.006), "maple")
	tube([Vector3(0, 0, 0), Vector3(0, 0, 0.055), Vector3(0, 0.012, 0.066)], 0.003, SchoolKit.CHROME)
	handle("Ring the triangle", Vector3(0.24, 0.24, 0.08), Vector3(0, -0.2, 0.06), func(_player: Player) -> void:
		sound("school_triangle", Vector3(0, -0.2, 0.06), -7.0)
		var sway := create_tween().set_trans(Tween.TRANS_SINE)
		for i: int in 6:
			sway.tween_property(_swing, "rotation:z", 0.22 * pow(-0.7, i), 0.22)
		sway.tween_property(_swing, "rotation:z", 0.0, 0.2))
