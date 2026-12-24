extends Prop
## A teaching model of an eye, larger than life, on its own small table. The
## front lifts off, and it can be turned to face whoever is late.

var turned := 0

var _ball: Node3D


func _ready() -> void:
	remember()
	_ball = pivot(Vector3(0, 1.05, 0))
	for ring: Array in [[0.082, 0.147, "#4f8a74 r0.25"], [0.04, 0.1665, "#0c1110 r0.1"]]:
		var cap := lathe([Vector2(ring[0], -0.03), Vector2(ring[0], 0.0), Vector2(ring[0] * 0.6, 0.009), Vector2(0, 0.012)], Vector3(0, 0, ring[1]), ring[2], _ball)
		cap.rotation.x = PI / 2.0
	for i: int in 7: # Veins, for the students who came in tired.
		var angle := TAU * i / 7.0
		var path: Array[Vector3] = []
		for step: int in 5:
			var away := 0.75 + step * 0.22
			path.append(Vector3(cos(angle + sin(step * 1.7) * 0.12) * sin(away), sin(angle + sin(step * 1.7) * 0.12) * sin(away), cos(away)) * 0.1705)
		tube(path, 0.0014, "#b0463a r0.5", _ball)
	handle("Turn the eye", Vector3(0.42, 0.5, 0.42), Vector3(0, 1.02, 0), func(_player: Player) -> void:
		turned = (turned + 1) % 5
		sound("security_training_button", _ball.position, -10.0, 0.7)
		create_tween().tween_property(_ball, "rotation:y", _angle(), 0.5).set_trans(Tween.TRANS_SINE)
		if turned == 0:
			Captions.say(self, "It is looking at the clock again."))
	_ball.rotation.y = _angle()


func _angle() -> float:
	return [0.25, 0.75, 1.1, -0.5, -0.1][turned]


func capture() -> int:
	return turned


func restore(state: Variant) -> void:
	turned = clampi(int(state), 0, 4)
	_ball.rotation.y = _angle()
