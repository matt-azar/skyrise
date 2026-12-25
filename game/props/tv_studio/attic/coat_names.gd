extends Prop
## The low coat hooks for the audience, each with a child's name on it.

const NAMES: Array[String] = ["NORA", "BEA", "SAM", "THEO", "INES", "ROSA"]


func _ready() -> void:
	for i: int in NAMES.size():
		words(NAMES[i], 0.036, Vector3(-1.0 + i * 0.4, 1.295, 0.0075), Color("14213d") if i % 3 != 1 else Color("e2d8c2"), "bold")
	for coat: Array in [[-1.0, "#9c4322"], [-0.2, "#32426e"], [0.2, "#34787c"]]: # Some of them came.
		TintedModel.add(self, "clothes_overcoat", coat[1], Transform3D(Basis.from_scale(Vector3(0.56, 0.5, 0.62)), Vector3(coat[0], 1.2, 0.1)), 0.92)
	handle("Look at the mitten", Vector3(0.2, 0.24, 0.12), Vector3(1.0, 1.05, 0.06), func(_by: Player) -> void:
		Captions.say(self, "A child's left mitten."))
