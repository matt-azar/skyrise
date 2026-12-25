extends Prop
## A box of doughnuts for the night desk. There is always one more.

const GLAZES: Array[String] = ["#d9a878 r0.45", "#e8d3b0 r0.35", "#5a2e1a r0.3"]
const SPOTS: Array[Vector2] = [Vector2(-0.09, -0.045), Vector2(0, -0.045), Vector2(0.09, -0.045), Vector2(-0.09, 0.045), Vector2(0, 0.045)]
const BITES := 3

var _taken := 0


func _ready() -> void:
	for i: int in SPOTS.size():
		TintedModel.add(self, "food_doughnut", GLAZES[i % GLAZES.size()], Transform3D(Basis(Vector3.UP, i * 1.9), Vector3(SPOTS[i].x, 0.03, SPOTS[i].y)))
	handle("Take a doughnut", Vector3(0.3, 0.12, 0.22), Vector3(0, 0.05, 0), func(player: Player) -> void:
		_taken += 1
		sound("page", Vector3.ZERO, -18.0, 1.4)
		Hands.of(player).take(_doughnut(GLAZES[_taken % GLAZES.size()])))


func _doughnut(glaze: String) -> Held:
	var held := Held.new(&"doughnut", "Doughnut", Vector3(0.1, 0.04, 0.1))
	held.verb = "Eat"
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.7), Vector3(0.18, -0.2, -0.4))
	held.data["left"] = BITES
	var ring := TintedModel.add(held, "food_doughnut", glaze)
	held.on_use = func(player: Player) -> void:
		held.data["left"] = int(held.data.left) - 1
		Sounds.play(player.camera, "bite", Vector3.ZERO, -10.0)
		if int(held.data.left) <= 0:
			Hands.of(player).discard()
		else:
			ring.scale = Vector3.ONE * (0.55 + 0.15 * int(held.data.left))
	return held
