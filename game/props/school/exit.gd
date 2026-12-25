extends Prop
## An exit sign that is always on. The origin is where it hangs from the ceiling.


func _ready() -> void:
	part(SchoolKit.shape("walls/small", "Exit"), Vector3.ZERO)
	var cells: Array[Array] = []
	for side: float in [0.0, PI]:
		var way := 1.0 if side == 0.0 else -1.0
		cells.append([SchoolKit.picture("sign_exit", Vector2(0.32, 0.18), 2.2, Rect2(0.02, 0.24, 0.96, 0.52)), SchoolKit.at(0, -0.2, way * 0.026, Vector3(0, side, 0))])
	part(SchoolKit.join(cells), Vector3.ZERO)
	var glow := lamp(Vector3(0, -0.35, 0), Color("ff4a2c"), 0.28, 3.4)
	glow.light_specular = 1.0
