class_name HotelDeskBell
extends Prop
## The bell on the front desk.

var _dome: Node3D


func _ready() -> void:
	cylinder(0.048, 0.012, Vector3(0, 0.006, 0), "hotel_walnut")
	_dome = pivot(Vector3(0, 0.014, 0))
	# A dome with a lip, and the plunger's mushroom button in a collar.
	lathe([Vector2(0.042, 0), Vector2(0.044, 0.003), Vector2(0.041, 0.007), Vector2(0.039, 0.016), Vector2(0.033, 0.029),
			Vector2(0.022, 0.036), Vector2(0.01, 0.04), Vector2(0.009, 0.044), Vector2(0.004, 0.045), Vector2(0.004, 0.051),
			Vector2(0.012, 0.053), Vector2(0.013, 0.056), Vector2(0.009, 0.061), Vector2(0, 0.063)], Vector3.ZERO, "hotel_gold", _dome)
	for i: int in 3:
		var at := Vector3(sin(TAU * i / 3.0 + 0.5), 0, cos(TAU * i / 3.0 + 0.5)) * 0.045
		ball(0.0035, at + Vector3(0, 0.012, 0), "hotel_gold")
	handle("Ring the bell", Vector3(0.12, 0.1, 0.12), Vector3(0, 0.05, 0), _ring)


func _ring(_player: Player) -> void:
	sound("hotel_bell", Vector3(0, 0.05, 0), -4.0, randf_range(0.99, 1.01))
	var tween := create_tween()
	tween.tween_property(_dome, "scale:y", 0.88, 0.04)
	tween.tween_property(_dome, "scale:y", 1.0, 0.12)
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.tell(&"bell")
