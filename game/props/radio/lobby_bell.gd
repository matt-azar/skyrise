extends Prop
## A bell for service.

var _button: Node3D


func _ready() -> void:
	_button = pivot(Vector3(0, 0.052, 0))
	cylinder(0.004, 0.012, Vector3.ZERO, "chrome", _button)
	lathe([Vector2(0, 0), Vector2(0.009, 0), Vector2(0.009, 0.004), Vector2(0, 0.006)], Vector3(0, 0.005, 0), "chrome", _button)
	handle("Ring for service", Vector3(0.12, 0.12, 0.12), Vector3(0, 0.05, 0), _press)


func _press(_player: Player) -> void:
	sound("order_bell", Vector3(0, 0.04, 0), -8.0, 1.25)
	var tween := create_tween()
	tween.tween_property(_button, "position:y", 0.046, 0.04)
	tween.tween_property(_button, "position:y", 0.052, 0.08)
