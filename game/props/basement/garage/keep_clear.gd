class_name GarageKeepClear
extends Prop
## A patch of floor in front of a door. A car left on it is put back in its bay
## once nobody is looking.

const GROUP := &"garage_keep_clear"

@export var width := 4.0
@export var depth := 3.0


func _ready() -> void:
	add_to_group(GROUP)


func covers(car: GarageCar) -> bool:
	if absf(car.global_position.y - global_position.y) > 1.5:
		return false
	var half := Vector2(car.spec.half, float(car.spec.length) / 2.0)
	for x: float in [-1.0, 0.0, 1.0]:
		for z: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			var at := to_local(car.global_transform * Vector3(x * half.x, 0, z * half.y))
			if absf(at.x) < width / 2.0 and absf(at.z) < depth / 2.0:
				return true
	return false
