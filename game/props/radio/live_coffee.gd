extends Prop
## The quartet's coffee.


func _ready() -> void:
	handle("Check the coffee", Vector3(0.5, 0.14, 0.5), Vector3(0, 0.56, 0), func(_player: Player) -> void:
		sound("radio_handset", Vector3(0, 0.5, 0), -20.0, 1.8)
		Captions.say(self, "Four cups, cold. The orange one is hot."))
