extends Prop
## Snacks for the road, on a shelf open to both sides. `kinds` names them, left
## to right on the front and then on the back.

@export var kinds := "chips,nuts,pie,gum"

const LEVELS: Array[float] = [0.22, 0.58, 0.94]


func _ready() -> void:
	var names := kinds.split(",")
	for i: int in names.size():
		var back := i >= 2
		var side := pivot(Vector3.ZERO)
		side.rotation.y = PI if back else 0.0
		var middle := -0.52 if i % 2 == 0 else 0.52
		var places: Array[Transform3D] = []
		var small := names[i] == "gum"
		for level: float in LEVELS:
			for column: int in (8 if small else 6):
				for deep: int in 2:
					var x := middle + (column - (3.5 if small else 2.5)) * (0.12 if small else 0.16)
					places.append(Transform3D(Basis(Vector3.UP, 0.12 * sin(column * 7.0 + level * 31.0 + deep)), Vector3(x, level, 0.3 - deep * 0.1)))
		side.add_child(RestStopThings.row(names[i], places))
		var title: String = RestStopThings.KINDS[names[i]].title
		side.add_child(_take("Take " + title, names[i], middle))


func _take(prompt: String, kind: String, x: float) -> Interactable:
	var spot := Interactable.new()
	spot.prompt = prompt
	spot.position = Vector3(x, 0.68, 0.28)
	Blocks.add_shape(spot, "Shape", Vector3(1.0, 1.1, 0.24), Vector3.ZERO)
	spot.used.connect(func(player: Player) -> void:
		sound("office80_wrapper", Vector3(x, 0.9, 0), -12.0)
		Hands.of(player).take(RestStopThings.make(kind)))
	return spot
