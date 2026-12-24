extends Prop
## A glass case of small things from a grand tour. The case is made of boxes in
## the floor data; this lets each thing be looked at.

const THINGS: Array[Array] = [
	[Vector3(-0.62, 1.05, 0), "Look at the iron tower", "The Eiffel Tower. The label says Paris, 1926."],
	[Vector3(-0.3, 1.0, 0), "Look at the pyramids", "The pyramids at Giza, carved in sandstone."],
	[Vector3(0.02, 1.05, 0), "Look at the leaning tower", "The leaning tower of Pisa, in alabaster."],
	[Vector3(0.34, 1.0, 0), "Look at the windmill", "A windmill from Holland. The sails turn."],
	[Vector3(0.64, 1.0, 0), "Look at the bell", "A brass bell from a village that is now under a reservoir."],
	[Vector3(-0.62, 1.5, 0), "Look at the lighthouse", "A lighthouse made of seashells."],
	[Vector3(-0.3, 1.5, 0), "Look at the shell", "A queen conch from Nassau."],
	[Vector3(0.02, 1.53, 0), "Look at the tiny hotel", "A model of the Evenholm. One window on the third story is painted yellow."],
	[Vector3(0.34, 1.5, 0), "Look at the empty stand", "The stand is empty. The label says it is out for repair."],
	[Vector3(0.64, 1.5, 0), "Look at the snow globe", "A snow globe with a small street in it."],
]


func _ready() -> void:
	for thing: Array in THINGS:
		handle(thing[1], Vector3(0.26, 0.32, 0.2), thing[0], func(_player: Player) -> void:
			sound("hotel_lib_bell" if thing[1] == "Look at the bell" else "hotel_lib_tick", thing[0], -14.0, 1.0 if thing[1] != "Look at the bell" else 1.4)
			Captions.say(self, thing[2]))
