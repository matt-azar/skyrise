extends Prop
## A glass case of what has been here longest. Each thing can be read about.

const THINGS: Array[Array] = [
	["dentures", "#cfc2a4", -0.62, 1.22, "Dentures. Found 1933."],
	["ear_trumpet", "#b08a3c", -0.2, 1.22, "Ear trumpet. Found 1912, in the lobby."],
	["hotel_key", "#8f2f22", 0.2, 1.22, "Key to room 2508. The hotel has since changed the lock."],
	["spectacles", "#2a2622", 0.6, 1.22, "Reading glasses. Found 1940."],
	["doll", "#5d7f98", -0.58, 0.82, "Doll. Found 1951."],
	["bone", "#cfc2a4", 0.0, 0.82, "Bone. Found 1949, on the subway platform."],
	["trophy", "#b08a3c", 0.6, 0.82, "First prize, bowling. Not engraved."],
]


func _ready() -> void:
	for thing: Array in THINGS:
		var made := part(FreightThings.mesh(thing[0], thing[1]), Vector3(thing[2], thing[3], 0.02))
		if thing[0] == "doll":
			made.rotation.y = PI
		if thing[0] == "bone":
			made.scale = Vector3.ONE * 0.8
		handle("Read the card", Vector3(0.36, 0.34, 0.3), Vector3(thing[2], thing[3] + 0.14, 0.06), func(_player: Player) -> void:
			Captions.say(self, thing[4]))
		box(Vector3(0.11, 0.05, 0.004), Vector3(thing[2], thing[3] + 0.022, 0.17), "#e6dcc0 r0.8").rotation.x = -0.5
