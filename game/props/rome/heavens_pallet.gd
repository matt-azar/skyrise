extends Prop
## A straw pallet under the firmament. The machinist tried the stars from here.

var _seat: PierSeat


func _ready() -> void:
	var mount := pivot(Vector3(0, 0.42, 0.55)) # The head, looking up along the bed at the northern star.
	mount.rotation.x = deg_to_rad(48.0)
	_seat = PierSeat.add(self, "Lie down under the stars", "Mouse looks round     Esc gets up", Vector3(0.8, 0.4, 1.9), Vector3(0, 0.3, 0), mount, Vector3.ZERO)
	_seat.turn_limit = Vector2(110, 60)
	_seat.field_of_view = 88.0
