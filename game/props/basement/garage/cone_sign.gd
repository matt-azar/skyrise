extends Prop
## The board beside the cone course, facing +Z.

@export var course := "Cones"


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		var leg := box(Vector3(0.05, 1.1, 0.03), Vector3(side * 0.36, 0.54, -0.1), "#c9c4b4 r0.7")
		leg.rotation.x = 0.16
	var board := pivot(Vector3(0, 0.75, -0.03))
	board.rotation.x = -0.16
	box(Vector3(0.86, 0.62, 0.02), Vector3.ZERO, "#e6b030 r0.6", board)
	words("NEW MEN\nPRACTICE HERE", 0.105, Vector3(0, 0.1, 0.012), Color("2a2320"), "bold", board)
	words("If you hit one, set them all up.  Sal", 0.044, Vector3(0, -0.2, 0.012), Color("a03028"), "hand", board)
	Blocks.add_shape(self, "Board", Vector3(0.88, 1.1, 0.2), Vector3(0, 0.55, -0.06))
	handle("Set up the cones", Vector3(0.86, 0.7, 0.14), Vector3(0, 0.75, 0.05), func(_player: Player) -> void:
		get_parent().get_node(NodePath(course)).call(&"set_up"))
	Blocks.light_from_probes(self)
