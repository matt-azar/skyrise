extends Prop
## The bell on the admissions desk. After a few rings Miss Greer answers over the
## loudspeakers, from wherever she is.

const REPLIES: Array[String] = ["bell_1", "bell_2", "bell_3"]

var _rings := 0
var _top: Node3D
var _tween: Tween


func _ready() -> void:
	_top = pivot(Vector3(0, 0.03, 0))
	lathe([Vector2(0.046, -0.014), Vector2(0.047, -0.012), Vector2(0.042, 0.008), Vector2(0.026, 0.024), Vector2(0, 0.029)], Vector3.ZERO, HospitalFront.STEEL, _top)
	cylinder(0.006, 0.014, Vector3(0, 0.034, 0), HospitalFront.COBALT, _top)
	handle("Ring the bell", Vector3(0.12, 0.1, 0.12), Vector3(0, 0.05, 0), func(_player: Player) -> void: ring())


func ring() -> void:
	sound("desk_bell", Vector3(0, 0.05, 0), -8.0, randf_range(0.99, 1.01))
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_top, "position:y", 0.026, 0.04)
	_tween.tween_property(_top, "position:y", 0.03, 0.1)
	_rings += 1
	var hospital := Hospital.of(self)
	if hospital != null and _rings % 2 == 0:
		await get_tree().create_timer(1.2, false).timeout
		if is_inside_tree():
			hospital.page("hospital_front/" + REPLIES[(_rings / 2 - 1) % REPLIES.size()])
