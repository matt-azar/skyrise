extends Prop
## A tray with a decanter of sherry and small glasses.


func _ready() -> void:
	var decanter := pivot(Vector3(-0.05, 0.012, -0.03))
	HotelFood.turned(decanter, [0.0, 0.0, 0.05, 0.0, 0.056, 0.03, 0.052, 0.085, 0.017, 0.14, 0.014, 0.19, 0.022, 0.2, 0.0, 0.2], Vector3.ZERO, "#c8d4d0 r0.05 a0.3", 20)
	HotelFood.turned(decanter, [0.0, 0.006, 0.046, 0.006, 0.051, 0.03, 0.049, 0.075, 0.0, 0.075], Vector3.ZERO, "#5a2a0e r0.08 a0.85", 20)
	var stopper := pivot(Vector3(0, 0.19, 0), decanter)
	HotelFood.turned(stopper, [0.0, 0.0, 0.01, 0.0, 0.012, 0.016, 0.024, 0.03, 0.02, 0.055, 0.0, 0.065], Vector3.ZERO, "#c8d4d0 r0.05 a0.5", 10)
	for i: int in 4:
		HotelFood.turned(self, [0.0, 0.0, 0.026, 0.0, 0.004, 0.008, 0.004, 0.04, 0.02, 0.055, 0.026, 0.09, 0.024, 0.09, 0.018, 0.058, 0.0, 0.05], Vector3(0.07 + 0.03 * (i % 2), 0.012, -0.08 + 0.055 * i), "#c8d4d0 r0.06 a0.3", 12)
	handle("Pour a sherry", Vector3(0.36, 0.3, 0.34), Vector3(0, 0.15, 0), func(player: Player) -> void:
		var pour := create_tween()
		pour.tween_property(stopper, ^"position:y", 0.3, 0.2)
		pour.tween_property(decanter, ^"rotation:z", -0.8, 0.35)
		pour.tween_interval(0.5)
		pour.tween_property(decanter, ^"rotation:z", 0.0, 0.3)
		pour.tween_property(stopper, ^"position:y", 0.19, 0.2)
		sound("hotel_pour", Vector3(0, 0.2, 0), -12.0, 1.3)
		Hands.of(player).take(HauntedSupper.drink("sherry", "Glass of sherry", "#6a3010 r0.08", ["Dry as the family.", "Raisins, and church.", "The level in the decanter has not gone down."], "Empty. The Reverend would sympathize.", true)))
