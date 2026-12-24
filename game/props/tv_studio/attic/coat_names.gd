extends Prop
## The low coat hooks for the audience, each with a child's name on it.

const NAMES: Array[String] = ["NORA", "BEA", "SAM", "THEO", "INES", "IVY"]


func _ready() -> void:
	for i: int in NAMES.size():
		words(NAMES[i], 0.036, Vector3(-1.0 + i * 0.4, 1.295, 0.0075), Color("14213d") if i % 3 != 1 else Color("e2d8c2"), "bold")
	handle("Look at the mitten", Vector3(0.2, 0.24, 0.12), Vector3(1.0, 1.05, 0.06), func(_by: Player) -> void:
		Captions.say(self, "One child's mitten, left."))
