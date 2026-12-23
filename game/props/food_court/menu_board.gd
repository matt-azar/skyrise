extends Prop
## The lit menu over a counter, listing what the stall sells.

@export var stall := "noodles"


func _ready() -> void:
	var data := FoodCourt.stall(stall)
	var tint := Color(String(data.color))
	for i: int in data.dishes.size():
		var x := (i - 1) * 1.15
		var dish: Dictionary = data.dishes[i]
		words(dish.name, 0.1, Vector3(x, 0.5, 0.045), Color("2a2230"), "sign")
		words(dish.note, 0.05, Vector3(x, 0.4, 0.045), Color("5a5260"), "sign_light")
		words("%.2f" % dish.price, 0.12, Vector3(x, 0.22, 0.045), tint.darkened(0.35), "bold")
