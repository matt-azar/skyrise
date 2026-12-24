extends Prop
## A table's napkin holder.


func _ready() -> void:
	handle("Take a napkin", Vector3(0.14, 0.13, 0.1), Vector3(0, 0.06, 0), func(player: Player) -> void:
		Hands.of(player).take(Kitchen.make("napkin"))
		sound("page", Vector3(0, 0.1, 0), -14.0, 1.5))
