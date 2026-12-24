extends GymRingProp
## The ringside bell. It rings.

var _hammer: Node3D


func _ready() -> void:
	lathe([Vector2(0.105, 0), Vector2(0.11, 0.008), Vector2(0.1, 0.035), Vector2(0.06, 0.058), Vector2(0, 0.064)], Vector3(0, 0.05, 0), "chrome")
	_hammer = pivot(Vector3(0.13, 0.03, 0))
	cylinder(0.005, 0.09, Vector3(0, 0.045, 0), "chrome", _hammer)
	ball(0.015, Vector3(0, 0.09, 0), "#e4572e r0.4", _hammer)
	_hammer.rotation.z = -0.5
	handle("Ring the bell", Vector3(0.3, 0.16, 0.26), Vector3(0, 0.08, 0), func(_by: Player) -> void: ring())


func ring() -> void:
	sound(S + "bell", Vector3(0, 0.1, 0), 2.0)
	var tween := create_tween()
	tween.tween_property(_hammer, "rotation:z", 0.28, 0.05)
	tween.tween_property(_hammer, "rotation:z", -0.5, 0.22).set_trans(Tween.TRANS_BACK)
	GymClub.tell(self, &"bell")
	fact("gym_ring_bell")
