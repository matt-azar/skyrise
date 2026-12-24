class_name HotelDeskBell
extends Prop
## The bell on the front desk.

var _dome: Node3D


func _ready() -> void:
	cylinder(0.048, 0.012, Vector3(0, 0.006, 0), "hotel_walnut")
	_dome = pivot(Vector3(0, 0.014, 0))
	lathe([Vector2(0.042, 0), Vector2(0.041, 0.012), Vector2(0.034, 0.028), Vector2(0.02, 0.037), Vector2(0.0, 0.04)], Vector3.ZERO, "hotel_gold", _dome)
	cylinder(0.006, 0.018, Vector3(0, 0.046, 0), "hotel_gold", _dome)
	handle("Ring the bell", Vector3(0.12, 0.1, 0.12), Vector3(0, 0.05, 0), _ring)


func _ring(_player: Player) -> void:
	sound("hotel_bell", Vector3(0, 0.05, 0), -4.0, randf_range(0.99, 1.01))
	var tween := create_tween()
	tween.tween_property(_dome, "scale:y", 0.88, 0.04)
	tween.tween_property(_dome, "scale:y", 1.0, 0.12)
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.tell(&"bell")
