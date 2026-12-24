extends Prop
## The pipes along a wall, in the colors of what they carry. Nobody painted a
## name on the black one.

const NAMES: Array[Array] = [
	["SEA  >", 2.95, 0.285, 0.09], ["FRESH  >", 2.62, 0.24, 0.07], ["<  RETURN", 2.34, 0.215, 0.06], ["AIR  >", 2.13, 0.168, 0.045],
]

var _knocks := 0


func _ready() -> void:
	for line: Array in NAMES:
		for x: float in [-1.95, 2.2]:
			words(line[0], line[3], Vector3(x, line[1], line[2]), Color("f4f3e6"), "sign").shaded = true
	var unknown := handle("Knock on the black pipe", Vector3(1.6, 0.4, 0.24), Vector3(-1.4, 0.44, 0.28), knock)
	unknown.name = "BlackPipe"
	var sea := handle("Listen to the sea pipe", Vector3(0.3, 0.5, 0.2), Vector3(-3.45, 0.95, 0.32), func(_player: Player) -> void:
		sound("aquarium_plop", Vector3(-3.45, 1.0, 0.3), -14.0, 0.6)
		Captions.say(self, "It comes in from the harbor. You can hear a buoy."))
	sea.name = "SeaPipe"


func knock(_player: Player = null) -> void:
	_knocks += 1
	var at := Vector3(-1.4, 0.45, 0.3)
	sound("aquarium_knock", at, -4.0)
	var turn := _knocks
	await get_tree().create_timer(2.6, false).timeout
	if turn != _knocks:
		return
	sound("aquarium_knock", Vector3(3.6, 3.0, 0.3), -15.0, 0.82)
	if _knocks == 1:
		Captions.say(self, "Two knocks come back, from below.")
	elif _knocks == 3:
		await get_tree().create_timer(1.9, false).timeout
		sound("aquarium_knock", at, -3.0, 0.8)
		Captions.say(self, "And two more, from right here.")
	fact("aquarium_pipe_knocked")
