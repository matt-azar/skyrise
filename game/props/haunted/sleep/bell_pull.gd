extends HauntedSleep
## A velvet bell pull. Far below, a bell. Then somebody not coming.

const LINES: Array[String] = ["A bell, four floors down. Nobody has answered it since 1919.", "Steps on the servants' stair. They stop halfway, and go back to look something up.", "A bell rings below. A smaller one, quite near, rings back."]

var _strap: Node3D
var _pulls := 0
var _busy := false


func _ready() -> void:
	_strap = pivot(Vector3(0, 2.5, 0.03))
	box(Vector3(0.055, 1.35, 0.008), Vector3(0, -0.68, 0), "haunted_velvet_plum", _strap)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.004, 1.35, 0.01), Vector3(side * 0.024, -0.68, 0), "haunted_brass", _strap)
	lathe([Vector2(0, 0), Vector2(0.024, 0.0), Vector2(0.02, 0.06), Vector2(0.028, 0.08), Vector2(0.01, 0.1), Vector2(0, 0.1)] as Array[Vector2], Vector3(0, -1.46, 0), "haunted_brass", _strap)
	fuse(_strap)
	handle("Pull the bell rope", Vector3(0.14, 0.7, 0.1), Vector3(0, 1.28, 0.04), _pull)


func _pull(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_strap, "position:y", 2.42, 0.18)
	tween.tween_property(_strap, "position:y", 2.5, 0.3)
	sound("hotel_bell_far", Vector3(0, 0.2, -1), -8.0, 0.9)
	if house() != null:
		house().tell(&"bell", {"room": house().place_of(global_position)})
	if _pulls == 1:
		for i: int in 5:
			if not await pause(0.7 if i > 0 else 2.2):
				return
			sound(A + "step", Vector3(-3, -2.0, -2), -14.0 + i)
	else:
		if not await pause(2.0):
			return
		if _pulls > 1:
			sound("hotel_bell_1", Vector3(0, 1.5, 0), -20.0, 1.6)
	say_next(LINES, _pulls)
	_pulls += 1
	_busy = false
