extends LabFilesInside
## A glass float from a fishing net, found on a beach and sent in as something else.

var _ball: Node3D


func fill() -> void:
	straw(90, 0.12)
	_ball = crate.pivot(Vector3(0, 0.25, 0.03), self)
	var art := LabFilesArt.new()
	art.ball(Vector3.ONE * 0.33, Vector3.ZERO, "#5f9a86 r0.06 m0.1 a0.55", Vector3.ZERO, 24)
	art.ball(Vector3.ONE * 0.05, Vector3(0, 0.155, 0), "#3f7564 r0.1", Vector3.ZERO, 10) # Where it was sealed
	for i: int in 3: # What is left of its net
		art.tube(_ring(i * 60.0), 0.004, "#7a6a4a r0.95", 5)
	crate.part(art.build(), Vector3.ZERO, _ball)
	use("Turn the float", Vector3(0.36, 0.36, 0.36), Vector3(0, 0.25, 0.03), func(_player: Player) -> void:
		hear("lab_files_float", -8.0, randf_range(0.97, 1.03))
		create_tween().tween_property(_ball, "rotation:y", _ball.rotation.y + 0.9, 1.1).set_trans(Tween.TRANS_SINE)).name = "Float"


static func _ring(turn: float) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for k: int in 19:
		var a := TAU * k / 18.0
		path.append(Basis(Vector3.UP, deg_to_rad(turn)) * Vector3(cos(a), sin(a), 0) * 0.167)
	return path
