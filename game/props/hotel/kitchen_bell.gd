extends Prop
## The bell on the pass.


func _ready() -> void:
	HotelFood.turned(self, [0.0, 0.0, 0.05, 0.0, 0.05, 0.012, 0.0, 0.014], Vector3.ZERO, "hotel_walnut")
	HotelFood.turned(self, [0.042, 0.014, 0.045, 0.018, 0.042, 0.022, 0.039, 0.032, 0.03, 0.047, 0.012, 0.055, 0.008, 0.06, 0.0, 0.061], Vector3.ZERO, "hotel_gold")
	var button := cylinder(0.005, 0.014, Vector3(0, 0.063, 0), "chrome")
	var cap := ball(0.012, Vector3(0, 0.008, 0), "chrome", button)
	cap.scale = Vector3(1.0, 0.55, 1.0)
	handle("Ring for service", Vector3(0.13, 0.12, 0.13), Vector3(0, 0.05, 0), func(_player: Player) -> void:
		sound("order_bell", Vector3(0, 0.05, 0), -4.0, 1.1)
		var push := create_tween()
		push.tween_property(button, "position:y", 0.057, 0.04)
		push.tween_property(button, "position:y", 0.063, 0.1))
