extends HotelRoomDrawers
## A bedside table with two drawers, 0.46 wide and 0.58 tall.


func _depth() -> float:
	return 0.28


func _layout() -> Array[AABB]:
	return [AABB(Vector3(0, 0.455, 0.2), Vector3(0.4, 0.13, 0)), AABB(Vector3(0, 0.31, 0.2), Vector3(0.4, 0.13, 0))]
