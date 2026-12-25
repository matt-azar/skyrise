extends HospitalConsultingProp
## A card on the ceiling, for whoever is lying under it.


func _ready() -> void:
	var made := BowlingAssembly.new()
	var turned := Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0))
	var face := pivot(Vector3.ZERO)
	face.basis = turned
	made.text("Please lie still", 0.042, Vector3(0, 0.03, 0.0015), INK, "serif")
	made.text("and breathe normally.", 0.042, Vector3(0, -0.035, 0.0015), INK, "serif")
	for x: float in [-0.21, 0.21]:
		for y: float in [-0.13, 0.13]:
			made.ball(Vector3(0.012, 0.012, 0.006), Vector3(x, y, 0.001), COBALT, Vector3.ZERO, 10)
	part(made.build(), Vector3.ZERO, face).visibility_range_end = 4.0
