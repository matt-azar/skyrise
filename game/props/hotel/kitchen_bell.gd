extends Prop
## The bell on the pass. Ring it and something upstairs answers, once in a while.

var _rings := 0


func _ready() -> void:
	HotelFood.turned(self, [0.0, 0.0, 0.05, 0.0, 0.05, 0.012, 0.0, 0.014], Vector3.ZERO, "hotel_walnut")
	HotelFood.turned(self, [0.042, 0.014, 0.043, 0.02, 0.034, 0.044, 0.012, 0.055, 0.0, 0.056], Vector3.ZERO, "hotel_gold")
	var button := cylinder(0.007, 0.014, Vector3(0, 0.063, 0), "chrome")
	handle("Ring for service", Vector3(0.13, 0.12, 0.13), Vector3(0, 0.05, 0), func(_player: Player) -> void:
		_rings += 1
		sound("order_bell", Vector3(0, 0.05, 0), -4.0, 1.1)
		var push := create_tween()
		push.tween_property(button, "position:y", 0.057, 0.04)
		push.tween_property(button, "position:y", 0.063, 0.1)
		if _rings % 4 == 3:
			await get_tree().create_timer(2.6, false).timeout
			for hatch: Node in get_tree().get_nodes_in_group(HotelDumbwaiter.GROUP):
				if (hatch as HotelDumbwaiter).storey == 0:
					(hatch as Prop).sound("order_bell", Vector3(0, 3.0, 0), -22.0, 1.1)
			Captions.say(self, "Another bell answers, up the shaft."))
