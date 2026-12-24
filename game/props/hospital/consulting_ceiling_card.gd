extends HospitalConsultingProp
## A card on the ceiling, for whoever is lying under it.


func _ready() -> void:
	var made := BowlingAssembly.new()
	var turned := Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0))
	var face := pivot(Vector3.ZERO)
	face.basis = turned
	made.text("Breathe in.", 0.042, Vector3(0, 0.088, 0.0015), INK, "serif_italic")
	made.text("Breathe out.", 0.042, Vector3(0, 0.03, 0.0015), INK, "serif_italic")
	made.text("You were doing that already.", 0.023, Vector3(0, -0.035, 0.0015), INK, "serif_italic")
	made.text("This is how good you are at it.", 0.023, Vector3(0, -0.068, 0.0015), INK, "serif_italic")
	words("E. F.", 0.032, Vector3(0.15, -0.105, 0.0017), Color("17307f"), "hand", face)
	for x: float in [-0.21, 0.21]:
		for y: float in [-0.13, 0.13]:
			made.ball(Vector3(0.012, 0.012, 0.006), Vector3(x, y, 0.001), COBALT, Vector3.ZERO, 10)
	part(made.build(), Vector3.ZERO, face).visibility_range_end = 4.0
