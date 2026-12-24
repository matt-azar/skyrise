extends Prop
## Goggles to see farther under water with, and swimming caps on their pegs.

const CAPS: Array[String] = ["#1f57b8 r0.35", "#f1ece0 r0.35", "#e4572e r0.35", "#f2b632 r0.35", "#7fb9e0 r0.35"]
const NUMBERS: Array[String] = ["0117", "0243", "0308", "0086", "0064"]

var _goggles: Array[Node3D] = []
var _caps: Array[MeshInstance3D] = []
var _worn := -1


func _ready() -> void:
	for i: int in 4:
		var pair := pivot(Vector3(-0.42 + i * 0.28, 0.148, 0.11))
		var strap: Array[Vector3] = []
		for k: int in 13:
			var angle := PI * k / 12.0
			strap.append(Vector3(cos(angle) * 0.075, 0.012, -sin(angle) * 0.055))
		tube(strap, 0.004, "#17191d r0.6", pair)
		for side: float in [-1.0, 1.0]:
			var lens := part(Shapes.sphere(Vector3(0.056, 0.036, 0.024), Blocks.material(["#1f57b8 r0.1", "#17191d r0.1", "#3f8f5f r0.1", "#e4572e r0.1"][i])), Vector3(side * 0.034, 0.018, 0.0), pair)
			lens.rotation.y = side * 0.35
		tube([Vector3(-0.012, 0.018, 0.006), Vector3(0.012, 0.018, 0.006)] as Array[Vector3], 0.003, "#f1ece0 r0.4", pair)
		_goggles.append(pair)
	handle("Put on goggles", Vector3(1.25, 0.12, 0.2), Vector3(0, 0.19, 0.11), _on_goggles)
	for i: int in 5:
		var at := Vector3(-0.5 + i * 0.25, 0.52, 0.09)
		var cap := lathe([Vector2(0.092, 0.0), Vector2(0.097, 0.02), Vector2(0.094, 0.06), Vector2(0.075, 0.105), Vector2(0.04, 0.128), Vector2(0.0, 0.133)] as Array[Vector2], at, CAPS[i])
		cap.scale.z = 0.45
		_caps.append(cap)
		words(NUMBERS[i], 0.035, at + Vector3(0, -0.055, -0.062), Color("1c2b4a"), "bold")
		handle("Try on cap " + NUMBERS[i], Vector3(0.22, 0.2, 0.14), at + Vector3(0, 0.05, 0), _on_cap.bind(i))
	words("GOGGLES  CAPS", 0.06, Vector3(0, 0.77, 0.026), Color("1f57b8"), "round")


func _on_goggles(_player: Player) -> void:
	var pool := GymPool.of(self)
	pool.goggles = not pool.goggles
	_goggles[1].visible = not pool.goggles
	for child: Node in get_children():
		if child is Interactable and "goggles" in (child as Interactable).prompt:
			(child as Interactable).prompt = "Take off the goggles" if pool.goggles else "Put on goggles"
	sound("gym_pool_flip", Vector3(0, 0.2, 0.1), -8.0, 1.3)
	Captions.say(self, "Goggles on. You will see farther under water." if pool.goggles else "Goggles off.")


func _on_cap(_player: Player, which: int) -> void:
	sound("gym_pool_flip", Vector3(0, 0.5, 0.1), -8.0, 0.8)
	if _worn == which:
		_caps[which].show()
		_worn = -1
		return
	if _worn >= 0:
		_caps[_worn].show()
	_worn = which
	_caps[which].hide()
	Captions.say(self, "It is wet, and still warm." if NUMBERS[which] == "0064" else "A cap. You are faster already.")
