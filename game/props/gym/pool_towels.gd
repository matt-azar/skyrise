extends Prop
## Clean towels, always the same number of them.

var _top: Array[Held] = []


func _ready() -> void:
	for i: int in 3:
		var towel := GymPoolGear.towel()
		towel.position = Vector3(-0.34 + i * 0.34, 0.985, 0.01)
		add_child(towel)
		Blocks.light_from_probes(towel)
		_top.append(towel)
	words("TOWELS", 0.09, Vector3(0, 1.31, 0.0), Color("f1ece0"), "round").position.z = -0.18
	handle("Take a towel", Vector3(1.05, 1.3, 0.42), Vector3(0, 0.75, 0.0), _on_used)


func _on_used(player: Player) -> void:
	sound("gym_pool_towel", Vector3(0, 1, 0), -12.0, 1.3)
	if Hands.has(self, "towel"):
		Hands.of(player).discard()
		return
	Hands.of(player).take(GymPoolGear.towel())
