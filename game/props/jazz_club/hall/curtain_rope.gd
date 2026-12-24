extends Prop
## The rope that draws the main curtain, tied off beside the stage.

var _rope: Node3D


func _ready() -> void:
	_rope = pivot(Vector3.ZERO)
	BarMesh.once("jazz_hall_rope", _rope, func() -> void:
		for x: float in [-0.05, 0.04]:
			tube([Vector3(x, 0.5, 0.06), Vector3(x, 4.7, 0.06)] as Array[Vector3], 0.013, "#c9b48c r0.9", _rope)
		for i: int in 3:
			tube([Vector3(-0.07, 1.0 + i * 0.03, 0.06), Vector3(0.0, 1.06 + i * 0.03, 0.09), Vector3(0.05, 1.12 + i * 0.03, 0.06)] as Array[Vector3], 0.012, "#c9b48c r0.9", _rope)
		lathe([Vector2(0.0, 0.3), Vector2(0.04, 0.3), Vector2(0.035, 0.46), Vector2(0.045, 0.5), Vector2(0.014, 0.56)] as Array[Vector2], Vector3(0.04, 0, 0.06), "#c77a55 r0.5 m0.4", _rope))
	handle("Pull the curtain rope", Vector3(0.26, 1.2, 0.2), Vector3(0, 1.25, 0.08), func(_player: Player) -> void:
		var tug := create_tween().set_trans(Tween.TRANS_SINE)
		tug.tween_property(_rope, "position:y", -0.28, 0.5)
		tug.tween_property(_rope, "position:y", 0.0, 0.9)
		get_tree().call_group(LullHallCurtain.GROUP, &"pull"))
