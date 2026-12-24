extends Prop
## The bell on the pass.


func _ready() -> void:
	HotelFood.turned(self, [0.0, 0.0, 0.05, 0.0, 0.05, 0.012, 0.0, 0.014], Vector3.ZERO, "hotel_walnut")
	HotelFood.turned(self, [0.042, 0.014, 0.043, 0.02, 0.034, 0.044, 0.012, 0.055, 0.0, 0.056], Vector3.ZERO, "hotel_gold")
	var button := cylinder(0.007, 0.014, Vector3(0, 0.063, 0), "chrome")
	handle("Ring for service", Vector3(0.13, 0.12, 0.13), Vector3(0, 0.05, 0), func(_player: Player) -> void:
		sound("order_bell", Vector3(0, 0.05, 0), -4.0, 1.1)
		var push := create_tween()
		push.tween_property(button, "position:y", 0.057, 0.04)
		push.tween_property(button, "position:y", 0.063, 0.1))
