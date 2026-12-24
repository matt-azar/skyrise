class_name LullOfficeHat
extends Prop
## Gus's second-best hat, on the stand.


func _ready() -> void:
	handle("Look in the hat", Vector3(0.36, 0.16, 0.36), Vector3(0.1, 0.05, 0.1), func(_by: Player) -> void:
		Captions.say(self, "The band inside says \"A. Lull.\"", 4.5))
