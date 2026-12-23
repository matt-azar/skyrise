class_name JellyTank
extends Tank
## Stands for all the jelly columns, so that the lighting desk and the
## spotter's card find them like any other tank. It draws nothing itself.


static func current(from: Node) -> JellyTank:
	return Tank.find(from, "jellies") as JellyTank


func light_tint() -> Color:
	return _look[0]


func _build_walls() -> void:
	pass


func _fill() -> void:
	pass
