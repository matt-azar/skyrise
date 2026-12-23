extends Prop
## A plate from the stall's own case, for people who would rather not order.

@export var dish := "croissant"


func _ready() -> void:
	var name_of_dish := String(FoodCourt.dish(dish).name)
	for i: int in 3:
		var plate := FoodCourt.build(dish)
		plate.position = Vector3((i - 1) * 0.24, 0, 0)
		add_child(plate)
	handle("Take " + name_of_dish.to_lower(), Vector3(0.7, 0.2, 0.3), Vector3(0, 0.08, 0), func(player: Player) -> void:
		Hands.of(player).take(FoodCourt.tray(dish, 58)))
