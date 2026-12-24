extends Prop
## A high chair. Its tray swings up, and there is always something left on it.

var is_up := false

var _hinge: Node3D


func _ready() -> void:
	remember()
	_hinge = pivot(Vector3(0, 0.75, -0.12))
	part(DinerCounterMesh.once("high chair tray", func(mesh: DinerCounterMesh) -> void:
		mesh.rounded(Vector3(0.38, 0.016, 0.22), 0.007, Vector3(0, 0, 0.29), "#f1e7d0 r0.35")
		mesh.tube([Vector3(-0.185, 0.012, 0.185), Vector3(-0.185, 0.012, 0.395), Vector3(0.185, 0.012, 0.395), Vector3(0.185, 0.012, 0.185)], 0.007, "chrome", 6)
		for side: float in [-1.0, 1.0]:
			mesh.rounded(Vector3(0.018, 0.018, 0.24), 0.006, Vector3(side * 0.175, -0.002, 0.1), "#c98f4c r0.45")
		for i: int in 9: # Cereal, in no order at all
			mesh.ball(Vector3(0.011, 0.005, 0.009), Vector3(sin(i * 2.4) * 0.03 * sqrt(i), 0.009, 0.3 + cos(i * 2.4) * 0.018 * sqrt(i)), "#dcae5a r0.8", Vector3(0, i * 50, 0), 6)), Vector3.ZERO, _hinge)
	handle("Move the tray", Vector3(0.42, 0.14, 0.4), Vector3(0, 0.76, 0.12), func(_player: Player) -> void: _set_up(not is_up))


func capture() -> bool:
	return is_up


func restore(state: Variant) -> void:
	_set_up(bool(state), true)


func _set_up(now: bool, instant := false) -> void:
	is_up = now
	var to := -1.9 if now else 0.0
	if instant:
		_hinge.rotation.x = to
		return
	sound("diner_counter_click", Vector3(0, 0.75, 0), -10.0, 0.8)
	create_tween().tween_property(_hinge, "rotation:x", to, 0.4).set_trans(Tween.TRANS_SINE)
