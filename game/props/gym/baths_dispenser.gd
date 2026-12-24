extends Prop
## Something that gives one thing at a push: soap over a sink.

@export var says := "It is pink pine soap."


func _ready() -> void:
	handle("Push the soap", Vector3(0.12, 0.2, 0.12), Vector3(0, 0, 0.05), func(_player: Player) -> void:
		sound("click", Vector3.ZERO, -10.0, 0.7)
		Captions.say(self, says))
