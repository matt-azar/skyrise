extends Prop
## A narwhale's tusk on two pegs.


func _ready() -> void:
	handle("Look at the tusk", Vector3(2.3, 0.16, 0.12), Vector3(0, 0, 0.09), func(_player: Player) -> void:
		sound("moby_library_ivory", Vector3.ZERO, -14.0, 0.7)
		Captions.say(self, "“… it would certainly be very convenient to him for a folder in reading pamphlets.”", 5.0))
