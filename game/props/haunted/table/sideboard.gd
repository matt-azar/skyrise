extends HauntedFitted
## The dining room's sideboard, with the soup plates and the good linen.


func _ready() -> void:
	remember()
	add_door(Vector2(0.56, 0.59), Vector3(-0.63, 0.39, 0.25), -1.0, "left cupboard")
	add_door(Vector2(0.56, 0.59), Vector3(0.63, 0.39, 0.25), 1.0, "right cupboard")
	var drawers: Array[Node3D] = []
	for i: int in 3:
		drawers.append(add_drawer(Vector2(0.58, 0.16), Vector3(-0.63 + 0.63 * i, 0.81, 0.245), 0.38, ["left", "middle", "right"][i] + " drawer"))
	# Soup plates, and one on top to take.
	for i: int in 7:
		HotelFood.turned(self, [0.0, 0.0, 0.06, 0.0, 0.085, 0.022, 0.118, 0.03, 0.119, 0.033, 0.084, 0.026, 0.0, 0.01], Vector3(-0.66, 0.395 + 0.012 * i, 0.08), HauntedSupper.CHINA)
	add_supply("soup_plate", Vector3(-0.66, 0.48, 0.08), self, Vector3(0.3, 0.18, 0.16), 0.1)
	for i: int in 4:
		HotelFood.turned(self, [0.0, 0.0, 0.05, 0.0, 0.1, 0.05, 0.13, 0.055, 0.1, 0.045, 0.0, 0.01], Vector3(-0.62, 0.1 + 0.02 * i, 0), HauntedSupper.CHINA)
	# A row of decanters on the right, empty since the Reverend.
	for i: int in 3:
		HotelFood.turned(self, [0.0, 0.0, 0.05, 0.0, 0.055, 0.03, 0.05, 0.09, 0.016, 0.14, 0.014, 0.19, 0.022, 0.2, 0.0, 0.2, 0.02, 0.21, 0.018, 0.25, 0.0, 0.26], Vector3(0.48 + 0.14 * i, 0.395, 0), ["#7a5030 r0.1 a0.5", "#c8d4d0 r0.06 a0.35", "#3a2438 r0.1 a0.6"][i], 14)
	rounded(Vector3(0.44, 0.1, 0.26), 0.03, Vector3(0.63, 0.15, 0), "#b8ac90 r0.95")
	# Drawers: napkins, candle snuffers, and playing cards for the wake.
	for i: int in 3:
		rounded(Vector3(0.15, 0.03, 0.2), 0.012, Vector3(-0.17 + 0.17 * i, 0.016, 0), ["#c8bca0 r0.95", "#241c22 r0.95", "#c8bca0 r0.95"][i], drawers[0])
	HotelFood.bar(drawers[1], [Vector3(-0.12, 0.01, 0.05), Vector3(0.1, 0.012, 0.02)], 0.004, "haunted_silver")
	HotelFood.turned(drawers[1], [0.018, 0.0, 0.0, 0.04], Vector3(0.11, 0.004, 0.02), "haunted_silver")
	handle("Look at the card", Vector3(0.12, 0.05, 0.12), Vector3(-0.05, 0.03, -0.06), func(_by: Player) -> void:
		Captions.say(self, "\"Mrs. Tansy: plates in the left cupboard. YOU put them there. T.\""), drawers[1])
	box(Vector3(0.1, 0.001, 0.07), Vector3(-0.05, 0.004, -0.06), "#d8ccac r1", drawers[1])
	rounded(Vector3(0.065, 0.025, 0.09), 0.004, Vector3(0.05, 0.014, 0), "#5a1f34 r0.6", drawers[2])
	handle("Cut the cards", Vector3(0.12, 0.07, 0.14), Vector3(0.05, 0.03, 0), func(_by: Player) -> void:
		sound("hotel_cards", Vector3(0.6, 0.8, 0.3), -10.0)
		Captions.say(self, ["The queen of spades.", "The queen of spades. Again.", "The ace of hearts. Somebody turned it over first.", "A blank card. It has been dealt before.", "Thirteen of clubs."].pick_random()), drawers[2])
