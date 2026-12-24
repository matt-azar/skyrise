extends Prop
## An egg in the grass. "Think him as a serpent's egg."


func _ready() -> void:
	var shell := ball(0.02, Vector3(0, 0.018, 0), "#cfc7ab r0.55")
	shell.scale = Vector3(0.88, 0.88, 1.6)
	handle("Look at the egg", Vector3(0.12, 0.1, 0.12), Vector3(0, 0.03, 0), func(_player: Player) -> void:
		Captions.say(self, "It is a snake’s egg, long and soft-shelled."))
