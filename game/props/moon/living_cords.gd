extends Prop
## Rubber cords on the wall, for arms that would otherwise forget what they are for.
## The origin is on the wall, at the hooks.



var _grips: Array[Node3D] = []
var _cords: Array[Node3D] = []
var _busy := false


func _ready() -> void:
	words("20 REPETITIONS DAILY", 0.022, Vector3(0, 0.02, 0.0288), Color("23302a"), "sign")
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 0.22, -0.08, 0.05)
		var cord := pivot(at)
		tube([Vector3.ZERO, Vector3(0, -0.5, 0)], 0.008, "#a84e2a r0.7", cord)
		_cords.append(cord)
		var grip := pivot(at + Vector3(0, -0.5, 0))
		part(MoonLivingKit.piece("parts_bunks", "cord_grip"), Vector3.ZERO, grip)
		_grips.append(grip)
	handle("Pull the cords", Vector3(0.62, 0.68, 0.12), Vector3(0, -0.4, 0.06), func(_player: Player) -> void: _pull())


func _pull() -> void:
	if _busy:
		return
	_busy = true
	sound("moon_living_twang", Vector3(0, -0.3, 0.1), -10.0, randf_range(0.9, 1.05))
	var out := create_tween()
	out.tween_method(_stretch, 0.0, 1.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	out.tween_method(_stretch, 1.0, 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await out.finished
	_busy = false


func _stretch(amount: float) -> void:
	for i: int in 2:
		var goal := Vector3(0, -0.5, 0).lerp(Vector3(0, -0.28, 0.95), amount)
		_cords[i].basis = Basis(Quaternion(Vector3.DOWN, goal.normalized())).scaled_local(Vector3(1.0 - amount * 0.35, goal.length() / 0.5, 1.0 - amount * 0.35))
		_grips[i].position = _cords[i].position + goal
