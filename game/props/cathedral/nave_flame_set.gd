extends Prop
## All the candles in the nave that always burn: four numbers for each, x, y, z and height.

@export var points: Array = []


func _ready() -> void:
	var at := PackedVector3Array()
	var tall := PackedFloat32Array()
	for i: int in range(0, points.size(), 4):
		at.append(Vector3(points[i], points[i + 1], points[i + 2]))
		tall.append(points[i + 3])
	CathedralNaveFlames.sized(self, at, tall)
