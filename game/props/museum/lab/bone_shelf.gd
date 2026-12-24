extends Prop
## Shelves of tagged bones. Each says what it is.

const BONES: Array[Array] = [
	["Uintatherium tusk", Vector3(-0.42, 1.36, 0), "Uintatherium, a rhino-sized plant eater with six horns and long upper tusks. Wyoming, Eocene."],
	["Allosaurus jaw", Vector3(0.36, 1.36, 0), "Allosaurus, part of the upper jaw. Colorado, late Jurassic."],
	["Mastodon molar", Vector3(-0.5, 0.96, 0), "Stegomastodon, an upper molar. It ground up plants in Colorado."],
	["Duckbill tail bone", Vector3(0.05, 0.96, 0), "Hypsibema, a big duckbilled dinosaur from North Carolina. One bone of a very long tail."],
	["Crocodile jaw", Vector3(0.45, 0.96, 0.02), "Borealosuchus. It lay in wait in Wyoming rivers alongside the last big dinosaurs."],
]


func _ready() -> void:
	for bone: Array in BONES:
		var at: Vector3 = bone[1]
		box(Vector3(0.075, 0.04, 0.001), at + Vector3(0.04, -0.02, 0.216), "#efe8d6 r0.8")
		tube([at + Vector3(0.0, 0.03, 0.1), at + Vector3(0.02, 0.012, 0.2), at + Vector3(0.03, 0.0, 0.217)], 0.001, "#c8b890")
		var said: String = bone[2]
		handle("Read tag: " + String(bone[0]).to_lower(), Vector3(0.34, 0.26, 0.4), at + Vector3(0, 0.12, 0.02),
				func(_player: Player) -> void: Captions.say(self, said))
