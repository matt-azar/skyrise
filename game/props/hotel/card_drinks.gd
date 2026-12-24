class_name HotelCardDrinks
extends Prop
## The card room's sideboard. The decanters pour, and never go down.

const DRINKS: Array[Array] = [["whisky", "#8a4a18 r0.1 a0.85", "Smoke, and something like a library."], ["rum", "#5a2410 r0.1 a0.85", "Sweet. It was poured for somebody else."], ["sherry", "#c89040 r0.1 a0.85", "Dry. It tastes of the word dry."]]


func _ready() -> void:
	for i: int in DRINKS.size():
		handle("Pour a " + String(DRINKS[i][0]), Vector3(0.14, 0.32, 0.16), Vector3(-0.62 + i * 0.17, 1.08, -0.04), func(player: Player) -> void: _pour(i, player))


func _pour(which: int, player: Player) -> void:
	var held := Held.new(&"drink", "Glass of " + String(DRINKS[which][0]), Vector3(0.08, 0.09, 0.08))
	Blocks.add_mesh(held, "Glass", Shapes.lathe(PackedVector2Array([Vector2(0.0001, 0.0), Vector2(0.034, 0), Vector2(0.038, 0.088)]), Blocks.material("#dfe8ea r0.05 a0.35"), 16), Vector3.ZERO)
	Blocks.add_mesh(held, "Drink", Shapes.lathe(PackedVector2Array([Vector2(0.0001, 0.006), Vector2(0.032, 0.006), Vector2(0.035, 0.04), Vector2(0.0001, 0.04)]), Blocks.material(DRINKS[which][1]), 16), Vector3.ZERO)
	held.verb = "Drink"
	held.pose.origin = Vector3(0.19, -0.24, -0.42)
	held.on_use = func(by: Player) -> void:
		(held.get_node(^"Drink") as Node3D).queue_free()
		held.id = &"empty_glass"
		held.title = "Empty glass"
		held.verb = ""
		held.on_use = Callable()
		Sounds.play(by, "slurp", Vector3(0, 1.5, 0), -16.0, 1.2)
		Captions.say(by, DRINKS[which][2])
		Hands.of(by).describe()
	sound("hotel_glass", Vector3(-0.45, 1.0, 0), -10.0, 0.8)
	Hands.of(player).take(held)
