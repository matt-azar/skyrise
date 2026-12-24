extends WhiteRoomDrawers
## The writing desk, with two drawers under its top.


func _make_drawers() -> void:
	for side: float in [-1.0, 1.0]:
		drawer(Vector2(0.5, 0.1), 0.42, Vector3(side * 0.3, 0.665, 0.29))
