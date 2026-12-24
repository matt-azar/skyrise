extends Prop
## A corduroy floor cushion on a rug with half moons on it.


func _ready() -> void:
	var kit := ModelKit.new()
	for i: int in 13: # Ribs.
		kit.box(Vector3(0.012, 0.008, 0.56), Vector3(-0.27 + i * 0.045, 0.207, 0), "#c06a2c", 0.0035)
	kit.rod(0.018, 0.01, Vector3(0, 0.211, 0), "#6b3414", Vector3.ZERO, ModelKit.Look.MATTE, 0.012)
	for ring: int in 3:
		var color: String = ["#e8b04a", "#b0402c", "#3f7a78"][ring]
		var moon: Array[Vector2] = []
		for i: int in 17:
			moon.append(Vector2(cos(PI * i / 16.0), sin(PI * i / 16.0)) * (0.62 - ring * 0.17))
		for side: float in [-1.0, 1.0]:
			kit.cut(moon, 0.0012, Vector3(0, 0.0092 + ring * 0.0008, 1.3 if side > 0 else -0.5), color, Vector3(-90, 0, 0) if side > 0 else Vector3(-90, 180, 0))
	kit.finish(self)
