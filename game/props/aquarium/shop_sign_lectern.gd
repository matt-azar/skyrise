extends "res://game/props/aquarium/shop_sign.gd"
## The same sign on a stand, tilted for reading over a rail.


func _size() -> Vector2:
	return Vector2(0.56, 0.42)


func _at() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-52)), Vector3(0, 1.0, 0.0) + Basis(Vector3.RIGHT, deg_to_rad(-52)) * Vector3(0, 0, 0.0215))
