extends LabFilesInside
## A tailor's dummy, used to fit chairs and coats. Its head and arm can be posed.

var _head: Node3D
var _arm: Node3D
var _turned := 0
var _raised := false


func fill() -> void:
	straw(30, 0.05)
	var suit := "#6f6a5c r0.85"
	var skin := "#d9c7a2 r0.55"
	var art := LabFilesArt.new()
	art.rounded(Vector3(0.34, 0.36, 0.2), 0.07, Vector3(0, 0.24, -0.08), suit) # Sitting on the floor of the crate
	for side: float in [-1.0, 1.0]:
		art.tube([Vector3(side * 0.09, 0.09, -0.04), Vector3(side * 0.11, 0.12, 0.2)], 0.055, suit, 12)
		art.ball(Vector3(0.09, 0.08, 0.13), Vector3(side * 0.11, 0.1, 0.22), "#2a211a r0.4", Vector3(-60, 0, 0), 12)
	art.prism(PackedVector2Array([Vector2(-0.05, 0.12), Vector2(0.05, 0.12), Vector2(0, 0)]), 0.01, Vector3(0, 0.29, 0.02), "#e4dfcd r0.8")
	art.prism(PackedVector2Array([Vector2(-0.012, 0.11), Vector2(0.012, 0.11), Vector2(0.016, 0.02), Vector2(0, 0), Vector2(-0.016, 0.02)]), 0.006, Vector3(0, 0.28, 0.027), "#7a2a22 r0.7")
	art.tube([Vector3(0.17, 0.37, -0.08), Vector3(0.21, 0.24, -0.04), Vector3(0.18, 0.15, 0.06)], 0.036, suit, 10)
	art.ball(Vector3(0.06, 0.05, 0.08), Vector3(0.17, 0.14, 0.09), skin)
	art.cylinder(0.035, 0.07, Vector3(0, 0.44, -0.08), skin, Vector3.ZERO, 16)
	art.box(Vector3(0.13, 0.035, 0.003), Vector3(0.0, 0.215, 0.028), "#ece6d4 r0.8", Vector3(-6, 0, 0))
	art.text("DUMMY NO. 1", 0.013, Vector3(0, 0.215, 0.032), "#26241f r0.8", "typed", Vector3(-6, 0, 0))
	crate.part(art.build(), Vector3.ZERO, self)
	_head = crate.pivot(Vector3(0, 0.48, -0.08), self)
	var face := LabFilesArt.new()
	face.ball(Vector3(0.17, 0.23, 0.19), Vector3(0, 0.1, 0), skin, Vector3.ZERO, 20)
	face.ball(Vector3(0.03, 0.045, 0.04), Vector3(0, 0.09, 0.095), skin)
	crate.part(face.build(), Vector3.ZERO, _head).visibility_range_end = 0
	_arm = crate.pivot(Vector3(-0.17, 0.37, -0.08), self)
	var arm := LabFilesArt.new()
	arm.tube([Vector3.ZERO, Vector3(-0.045, -0.13, 0.03), Vector3(-0.015, -0.18, 0.15)], 0.036, suit, 10)
	arm.ball(Vector3(0.05, 0.07, 0.09), Vector3(-0.012, -0.185, 0.19), skin)
	crate.part(arm.build(), Vector3.ZERO, _arm).visibility_range_end = 0
	use("Move the arm", Vector3(0.16, 0.24, 0.26), Vector3(-0.2, 0.24, 0.08), func(_player: Player) -> void:
		_raised = not _raised
		hear("lab_files_stuck", -18.0, 1.4)
		create_tween().tween_property(_arm, "rotation:x", -0.75 if _raised else 0.0, 0.5).set_trans(Tween.TRANS_SINE)).name = "Hand"
	use("Turn the head", Vector3(0.26, 0.42, 0.24), Vector3(0.03, 0.5, -0.03), func(_player: Player) -> void:
		_turned = (_turned + 1) % 3
		hear("lab_files_stuck", -18.0, 1.7)
		create_tween().tween_property(_head, "rotation:y", _way(), 0.5).set_trans(Tween.TRANS_SINE)).name = "Head"


func _way() -> float:
	return [0.0, 0.7, -0.7][_turned]


func capture() -> Variant:
	return {"head": _turned, "arm": _raised}


func restore(state: Variant) -> void:
	_turned = int(state.head) % 3
	_raised = bool(state.arm)
	_head.rotation.y = _way()
	_arm.rotation.x = -0.75 if _raised else 0.0
