extends HotelRoomDrawers
## A writing desk, 1.2 wide and 0.76 tall, with one shallow drawer.


func _layout() -> Array[AABB]:
	return [AABB(Vector3(0, 0.665, 0.265), Vector3(0.6, 0.1, 0))]
