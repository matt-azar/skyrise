class_name LullOfficeHat
extends Prop
## Gus's second-best hat, on the stand.


func _ready() -> void:
	handle("Look in the hat", Vector3(0.36, 0.16, 0.36), Vector3(0.1, 0.05, 0.1), func(_by: Player) -> void:
		Captions.say(self, "A band inside says \"A. Lull. If found, count it and send it back.\"", 4.5))
