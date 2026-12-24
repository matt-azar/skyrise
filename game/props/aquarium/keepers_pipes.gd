extends Prop
## The pipes along a wall, in the colors of what they carry. The black one has
## no name.

const NAMES: Array[Array] = [
	["SEA  >", 2.95, 0.285, 0.09], ["FRESH  >", 2.62, 0.24, 0.07], ["<  RETURN", 2.34, 0.215, 0.06], ["AIR  >", 2.13, 0.168, 0.045],
]


func _ready() -> void:
	for line: Array in NAMES:
		for x: float in [-1.95, 2.2]:
			words(line[0], line[3], Vector3(x, line[1], line[2]), Color("f4f3e6"), "sign").shaded = true
	var unknown := handle("Knock on the black pipe", Vector3(1.6, 0.4, 0.24), Vector3(-1.4, 0.44, 0.28), knock)
	unknown.name = "BlackPipe"
	var sea := handle("Listen to the sea pipe", Vector3(0.3, 0.5, 0.2), Vector3(-3.45, 0.95, 0.32), func(_player: Player) -> void:
		sound("aquarium_plop", Vector3(-3.45, 1.0, 0.3), -14.0, 0.6)
		Captions.say(self, "It comes in from the harbor."))
	sea.name = "SeaPipe"


func knock(_player: Player = null) -> void:
	sound("aquarium_knock", Vector3(-1.4, 0.45, 0.3), -4.0)
	fact("aquarium_pipe_knocked")
