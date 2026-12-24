extends HotelRoomDrawers
## A chest with two small drawers over two wide ones, 1.15 wide and 0.8 tall.


func _depth() -> float:
	return 0.38


func _layout() -> Array[AABB]:
	return [
		AABB(Vector3(-0.27, 0.665, 0.245), Vector3(0.52, 0.17, 0)), AABB(Vector3(0.27, 0.665, 0.245), Vector3(0.52, 0.17, 0)),
		AABB(Vector3(0, 0.455, 0.245), Vector3(1.06, 0.22, 0)), AABB(Vector3(0, 0.215, 0.245), Vector3(1.06, 0.22, 0)),
	]
