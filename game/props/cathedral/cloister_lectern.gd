extends Prop
## The lectern for the daily reading. The page lies on its slope, and the reader stands behind it.

const SLOPE := deg_to_rad(26.0)


func _ready() -> void:
	var desk := pivot(Vector3(0, 1.176, 0))
	desk.rotation = Vector3(0, PI, 0)
	var lie := pivot(Vector3.ZERO, desk)
	lie.rotation.x = SLOPE
	var made := BowlingAssembly.new()
	made.box(Vector3(0.45, 0.012, 0.325), Vector3(0, 0.006, 0.02), "#4d1a1c r0.6")
	for side: float in [-1.0, 1.0]:
		made.box(Vector3(0.206, 0.018, 0.3), Vector3(side * 0.106, 0.02, 0.02), "#d8ccac r0.95")
	made.box(Vector3(0.012, 0.0015, 0.36), Vector3(0.012, 0.0335, 0.045), "#8c2027 r0.8")
	part(made.build(), Vector3.ZERO, lie)
	for side: int in 2:
		var page := Document.new()
		page.name = ["Reading", "Prayer"][side]
		page.text = "cathedral_cloister/" + ["reading", "collect"][side]
		page.fixed = true
		page.position = Vector3(-0.106 if side == 0 else 0.106, 0.0315, 0.02)
		lie.add_child(page)
