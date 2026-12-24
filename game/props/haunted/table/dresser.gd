extends HauntedFitted
## The kitchen dresser. The silver is in the left drawer and a goblet stands on
## the shelf.

const WOODEN := "#33241a r0.65"


func _ready() -> void:
	remember()
	var titles := ["left", "middle", "right"]
	var drawers: Array[Node3D] = []
	for i: int in 3:
		var x := -0.63 + 0.63 * i
		drawers.append(add_drawer(Vector2(0.6, 0.18), Vector3(x, 0.74, 0.25), 0.4, titles[i] + " drawer", WOODEN))
	for i: int in 3:
		var x := -0.63 + 0.63 * i
		add_door(Vector2(0.6, 0.53), Vector3(x, 0.36, 0.25), -1.0 if i < 2 else 1.0, titles[i] + " cupboard", WOODEN)
	# The silver drawer, with green baize.
	box(Vector3(0.55, 0.004, 0.36), Vector3(0, 0.002, 0), "#26382a r1", drawers[0])
	for i: int in 4:
		for kind: int in 2:
			var at := Vector3(-0.2 + 0.05 * i + 0.24 * kind, 0.006, 0.0)
			HotelFood.bar(drawers[0], [at + Vector3(0, 0, 0.09), at + Vector3(0, 0.004, 0.02), at + Vector3(0, 0, -0.06)], 0.0035, "haunted_silver")
			if kind == 0:
				HotelFood.ball(drawers[0], Vector3(0.024, 0.008, 0.04), at + Vector3(0, 0, -0.075), "haunted_silver", 10)
			else:
				HotelFood.box(drawers[0], Vector3(0.012, 0.003, 0.07), at + Vector3(0, 0, -0.08), "haunted_silver")
	add_supply("silver_spoon", Vector3(0.0, 0.006, 0.0), drawers[0], Vector3(0.3, 0.08, 0.3))
	# String, a ball of it, and a drawer full of handles.
	HotelFood.ball(drawers[1], Vector3.ONE * 0.09, Vector3(-0.15, 0.045, 0.05), "#a08c60 r1")
	handle("Pull the string", Vector3(0.12, 0.12, 0.12), Vector3(-0.15, 0.05, 0.05), func(_by: Player) -> void:
		sound("rustle", Vector3(0, 0.7, 0.4), -14.0)
		Captions.say(self, ["It pulls back.", "It goes on for as long as you do.", "Too short to use, says the label. She kept it."].pick_random()), drawers[1])
	for i: int in 6:
		HotelFood.bar(drawers[1], [Vector3(0.02 + 0.035 * i, 0.008, -0.08), Vector3(0.05 + 0.035 * i, 0.012, 0.08)], 0.006, ["#7a5430 r0.8", "haunted_iron", "haunted_brass"][i % 3])
	for i: int in 3:
		rounded(Vector3(0.16, 0.035, 0.3), 0.014, Vector3(-0.18 + 0.18 * i, 0.02, 0), ["#b8ac90 r1", "#8a3a34 r1", "#b8ac90 r1"][i], drawers[2])
	# Cupboards.
	for i: int in 3:
		HotelFood.turned(self, [0.0, 0.0, 0.1, 0.0, 0.13 - 0.02 * i, 0.1, 0.12 - 0.02 * i, 0.1, 0.09, 0.01, 0.0, 0.01], Vector3(-0.63, 0.1 + 0.03 * i, 0), "#a8987a r0.4", 20)
	for i: int in 4:
		HotelFood.turned(self, [0.0, 0.0, 0.05, 0.0, 0.055, 0.12, 0.04, 0.14, 0.04, 0.155, 0.0, 0.155], Vector3(-0.18 + 0.12 * i, 0.355, 0), ["#7a1420 r0.1 a0.8", "#a88a3a r0.1 a0.8", "#4a1430 r0.1 a0.8", "#5a6a30 r0.1 a0.8"][i], 14)
	HotelFood.model(self, "brass_pot_01", Vector3(0.63, 0.1, 0))
	HotelFood.model(self, "brass_pot_02", Vector3(0.63, 0.355, 0))
	add_supply("wine_glass", Vector3(0.75, 1.642, -0.12), self, Vector3(0.12, 0.22, 0.14))
	handle("Grind some coffee", Vector3(0.2, 0.28, 0.2), Vector3(-0.76, 1.04, 0), func(_by: Player) -> void:
		sound("foley_ratchet", Vector3(-0.8, 1, 0), -12.0, 0.8)
		Captions.say(self, "A smell of coffee, strong enough to wake anybody. Nearly anybody."))
	handle("Open the caddy", Vector3(0.17, 0.2, 0.14), Vector3(0.8, 0.99, -0.03), func(_by: Player) -> void:
		sound("hotel_cloche", Vector3(0.8, 1, 0), -18.0, 1.6)
		Captions.say(self, "Tea, and a key that fits nothing in this house."))
