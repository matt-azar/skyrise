class_name DinerFood
## Draws anything on the menu from a DinerDish's `data`. What the grill and the fryer
## make is drawn by DinerGrillFood, and everything else by DinerFountainFood.

const COOKED: Array[String] = ["grill", "fryer"]


static func is_drink(item: String) -> bool:
	return item == "house_mix" or String(Diner.item(item).get("from", "")) in ["fountain", "coffee"] and item not in ["banana_split", "sundae"]


static func draw(root: Node3D, data: Dictionary) -> void:
	if String(Diner.item(data.get("item", "")).get("from", "")) in COOKED:
		DinerGrillFood.draw(root, data)
	else:
		DinerFountainFood.draw(root, data)
