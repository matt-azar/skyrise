extends HauntedFitted
## The icebox: milk for the cat, and what is left of other dinners.

const LEFTOVERS: Array[Array] = [
	["Aspic", "Something is in the aspic. It moves when you do.", "#8a5a28 r0.05 a0.7"], ["Half a pie", "For O., when he gets here. Dated 1884.", "#a87838 r0.8"], ["A covered bowl", "Under the cloth: a smaller covered bowl.", "#b8a888 r0.4"],
]


func _ready() -> void:
	remember()
	add_door(Vector2(0.43, 0.5), Vector3(-0.235, 1.1, 0.275), -1.0, "ice door")
	add_door(Vector2(0.43, 0.68), Vector3(-0.235, 0.46, 0.275), -1.0, "lower left door")
	add_door(Vector2(0.43, 0.5), Vector3(0.235, 1.1, 0.275), 1.0, "milk door")
	add_door(Vector2(0.43, 0.68), Vector3(0.235, 0.46, 0.275), 1.0, "lower right door")
	words("GLACIER", 0.04, Vector3(0, 1.35, 0.286), Color("1c140c"), "serif_bold")
	for i: int in 3:
		_draw_milk(pivot(Vector3(0.13 + 0.1 * i, 0.857, 0.02 * (i % 2))))
	handle("Take a bottle of milk", Vector3(0.36, 0.3, 0.3), Vector3(0.23, 1.0, 0), func(player: Player) -> void:
		if Hands.has(self, "milk"):
			Hands.of(player).discard()
			return
		var bottle := HotelFood.held("milk", "Bottle of milk", Vector3(0.08, 0.24, 0.08))
		_draw_milk(bottle)
		bottle.verb = "Drink"
		bottle.on_use = func(by: Player) -> void:
			Sounds.play(by.camera, "glug", Vector3.ZERO, -10.0)
			Captions.say(self, "Cold and sweet. Leave some for the cat.")
		Hands.of(player).take(bottle))
	for i: int in 3:
		var left := i < 1
		var at := Vector3(-0.235 if left else 0.235, 0.115 if i != 2 else 0.465, 0)
		_draw_leftover(i, at)
		handle("Look at the " + String(LEFTOVERS[i][0]).to_lower().trim_prefix("a "), Vector3(0.34, 0.2, 0.32), at + Vector3(0, 0.1, 0), func(_by: Player) -> void: Captions.say(self, LEFTOVERS[i][1]))
	handle("Touch the ice", Vector3(0.36, 0.34, 0.32), Vector3(-0.24, 1.0, 0), func(_by: Player) -> void:
		sound("ice", Vector3(-0.2, 1, 0), -12.0)
		Captions.say(self, "It has not melted since 1911. There is a small fish in it."))
	HotelFood.ball(self, Vector3(0.02, 0.03, 0.09), Vector3(-0.24, 1.0, 0.02), "#7a8a8a r0.3 m0.4", 10)


static func _draw_milk(root: Node3D) -> void:
	HotelFood.turned(root, [0.0, 0.0, 0.036, 0.0, 0.038, 0.01, 0.038, 0.13, 0.018, 0.18, 0.017, 0.21, 0.021, 0.22, 0.0, 0.222], Vector3.ZERO, "#e8e4d8 r0.1", 16)
	HotelFood.disc(root, 0.019, 0.004, Vector3(0, 0.223, 0), "#d8ceb0 r1")


func _draw_leftover(i: int, at: Vector3) -> void:
	HotelFood.turned(self, [0.0, 0.0, 0.08, 0.0, 0.15, 0.014, 0.148, 0.018, 0.0, 0.008], at, HauntedSupper.CHINA)
	match i:
		0:
			HotelFood.turned(self, [0.0, 0.0, 0.1, 0.0, 0.09, 0.05, 0.06, 0.06, 0.055, 0.1, 0.0, 0.11], at + Vector3(0, 0.012, 0), LEFTOVERS[0][2])
			HotelFood.ball(self, Vector3.ONE * 0.028, at + Vector3(0.02, 0.06, 0.04), "#e8e0d0 r0.2", 10)
			HotelFood.ball(self, Vector3.ONE * 0.013, at + Vector3(0.022, 0.061, 0.053), "#1a1a1a r0.1", 8)
		1:
			var outline := PackedVector2Array([Vector2(-0.12, 0), Vector2(0.12, 0)])
			for k: int in range(1, 12):
				outline.append(Vector2.from_angle(PI * k / 12.0) * 0.12)
			HotelFood.mesh(self, HauntedShapes.prism(outline, 0.045, Blocks.material(LEFTOVERS[1][2])), at + Vector3(0, 0.036, 0)).rotation.x = -PI / 2.0
		2:
			HotelFood.turned(self, [0.0, 0.0, 0.05, 0.0, 0.1, 0.08, 0.0, 0.1], at + Vector3(0, 0.012, 0), LEFTOVERS[2][2])
