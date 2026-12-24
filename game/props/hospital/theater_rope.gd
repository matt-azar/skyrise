extends Prop
## The bell rope. It rang the students in. Something still takes its places.

var _rope: Node3D
var _busy := false


func _ready() -> void:
	_rope = pivot(Vector3.ZERO)
	cylinder(0.011, 2.3, Vector3(0, -1.15, 0), "#8a7448 r1", _rope)
	part(Shapes.lathe(PackedVector2Array([Vector2(0, -2.46), Vector2(0.03, -2.45), Vector2(0.026, -2.3), Vector2(0.03, -2.26), Vector2(0.024, -2.2), Vector2(0.024, -1.86), Vector2(0.03, -1.83), Vector2(0.012, -1.78)]), Blocks.material("#5a1a14 r0.95")), Vector3.ZERO, _rope)
	handle("Ring the bell", Vector3(0.22, 1.1, 0.22), Vector3(0, -1.95, 0), _pull)


func _pull(_by: Player) -> void:
	if _busy:
		return
	_busy = true
	sound("hospital_theater_bell", Vector3(0, 0.3, 0), -4.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	for i: int in 2:
		tween.tween_property(_rope, ^"position:y", -0.16, 0.28)
		tween.tween_property(_rope, ^"position:y", 0.03, 0.5)
	tween.tween_property(_rope, ^"position:y", 0.0, 0.3)
	await get_tree().create_timer(3.2, false).timeout
	var house := HospitalTheater.of(self)
	if house != null and not house.is_lit:
		house.settle()
		await get_tree().create_timer(4.0, false).timeout
		house.answer(HospitalTheater.RESTLESS)
	_busy = false
