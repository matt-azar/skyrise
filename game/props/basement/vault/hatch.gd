extends Prop
## The escape door, painted shut from this side.


func _ready() -> void:
	handle("Knock", Vector3(1.1, 1.3, 0.2), Vector3(0, 1.4, 0.1), func(_player: Player) -> void:
		sound("vault_dog", Vector3(0, 1.4, 0), -14.0, 1.6))
	handle("Try the levers", Vector3(1.1, 0.7, 0.2), Vector3(0, 0.4, 0.1), func(_player: Player) -> void:
		sound("doors_rattle", Vector3(0, 0.6, 0), -14.0, 0.7)
		Captions.say(self, "It is painted shut from this side."))
