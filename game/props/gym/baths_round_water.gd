class_name GymRoundWater
extends Water
## Water in a round tub, `size.x` across.


func holds(point: Vector3) -> bool:
	var at := to_local(point)
	return Vector2(at.x, at.z).length() <= size.x / 2.0 and at.y <= 0.0 and at.y >= -size.y - 0.3
