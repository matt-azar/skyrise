class_name HotelBallChair
extends Prop
## A gilt chair that doesn't always stay where it was put.

var _home: Transform3D
var _seat: Seat


func _ready() -> void:
	add_to_group(&"hotel_ball_restless")
	_home = transform
	_seat = get_node_or_null(^"Seat1") as Seat


## Pushes it back a little and turns it, as if someone just stood up. Never far.
func shift() -> void:
	if _seat != null and _seat.sitter != null:
		return
	transform = _home
	translate_object_local(Vector3(randf_range(-0.08, 0.08), 0, -randf_range(0.05, 0.28)))
	rotate_object_local(Vector3.UP, randf_range(-0.7, 0.7))
