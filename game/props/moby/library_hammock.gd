extends "res://game/props/greenhouse/hammock.gd"
## The Sub-Sub-Librarian's hammock, slung between two of the ship's posts. In it
## the eyes travel along the backs of the books as she rolls.


func _build() -> void:
	creak = "moby_library_ladder"
	var canvas := (Blocks.material("moby_canvas_loose") as StandardMaterial3D).duplicate() as StandardMaterial3D
	canvas.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cloth := part(_cloth(), Vector3.ZERO, _hung)
	cloth.set_surface_override_material(0, canvas)
	var pieces: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		for i: int in 7:
			pieces.append([Ironwork.rod(Vector3(side * HALF, 0, 0), _point(side, (i / 6.0 - 0.5) * 2.0), 0.004, "#8f7a55 r0.95", 5), Vector3.ZERO])
		pieces.append([Ironwork.rod(_point(side, -1.0), _point(side, 1.0), 0.013, "#54402c r0.7"), Vector3.ZERO])
	pieces.append([Ironwork.box(Vector3(0.26, 0.1, 0.42), 0.045, "#d8caa6 r0.95"), Transform3D(Basis(Vector3.BACK, -0.62), _point(-0.76, 0.0) + Vector3(0.02, 0.07, 0))])
	pieces.append([Ironwork.box(Vector3(0.5, 0.025, 0.5), 0.012, "#26323c r0.95"), Transform3D(Basis(Vector3.BACK, 0.25), _point(0.45, 0.0) + Vector3(0, 0.03, 0))])
	part(Ironwork.join(pieces, "moby_library_hammock"), Vector3.ZERO, _hung)
