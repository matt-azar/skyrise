extends Prop
## The owners' brougham, with a bell cord to call the coachman.

var _cord: Node3D


func _ready() -> void:
	add_to_group(&"hollow")
	_cord = pivot(Vector3(-0.34, 1.98, 0.42))
	tube([Vector3.ZERO, Vector3(0, -0.24, 0)], 0.007, "#b7a16c r0.8", _cord)
	ball(0.022, Vector3(0, -0.26, 0), "#7a2018 r0.5", _cord)
	handle("Ring for the coachman", Vector3(0.2, 0.44, 0.2), Vector3(-0.34, 1.82, 0.42), func(_player: Player) -> void: _ring())


func _ring() -> void:
	sound("subway_carriage_bell", Vector3(0, 2.0, 0), -5.0)
	var pull := create_tween()
	pull.tween_property(_cord, ^"position:y", 1.9, 0.12)
	pull.tween_property(_cord, ^"position:y", 1.98, 0.2)
	fact("subway_carriage")
