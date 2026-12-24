extends Prop
## A glass case of small things from a grand tour. The case is made of boxes in
## the floor data; this lets each thing be looked at.

const THINGS: Array[Array] = [
	[Vector3(-0.62, 1.05, 0), "Look at the iron tower", "Paris, 1926. The lift inside it works. You can hear it if you hold your breath."],
	[Vector3(-0.3, 1.0, 0), "Look at the pyramids", "Giza, in sandstone. A very small door has been added at the back."],
	[Vector3(0.02, 1.05, 0), "Look at the leaning tower", "Pisa. It leans the other way from the postcard."],
	[Vector3(0.34, 1.0, 0), "Look at the windmill", "Holland. The sails were pointing up a moment ago."],
	[Vector3(0.64, 1.0, 0), "Look at the bell", "A bell from a drowned village. Ring it, says the label, and they will know you are well."],
	[Vector3(-0.62, 1.5, 0), "Look at the lighthouse", "From an island with no harbor. It turns once a day."],
	[Vector3(-0.3, 1.5, 0), "Look at the shell", "Put to the ear, it plays the lobby."],
	[Vector3(0.02, 1.53, 0), "Look at the tiny hotel", "The Evenholm, to scale. One window is lit. It is this one."],
	[Vector3(0.34, 1.5, 0), "Look at the empty stand", "\"The view from the train, near evening.\" The stand is empty. That seems right."],
	[Vector3(0.64, 1.5, 0), "Look at the snow globe", "A small street in winter. There is one set of footprints, and it stops."],
]


func _ready() -> void:
	for thing: Array in THINGS:
		handle(thing[1], Vector3(0.26, 0.32, 0.2), thing[0], func(_player: Player) -> void:
			sound("hotel_lib_bell" if thing[1] == "Look at the bell" else "hotel_lib_tick", thing[0], -14.0, 1.0 if thing[1] != "Look at the bell" else 1.4)
			Captions.say(self, thing[2]))
