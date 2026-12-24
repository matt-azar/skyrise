extends HauntedSleep
## Carpet slippers beside the guest bed. Look away and they face another way.

const TURNS: Array[Array] = [[Vector3(0, 0, 0), 0.0], [Vector3(-0.1, 0, -0.55), 2.6], [Vector3(-0.5, 0, -1.1), 2.1], [Vector3(0.05, 0, 0.1), 3.14]]

var place := 0

var _pair: Node3D


func _ready() -> void:
	_pair = pivot(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var one := pivot(Vector3(side * 0.07, 0, 0.01 * side), _pair)
		one.rotation.y = side * 0.06
		part(HauntedShapes.sphere(Vector3(0.095, 0.02, 0.26), Blocks.material("#3a2418 r0.9"), 14), Vector3(0, 0.01, 0), one)
		part(HauntedShapes.sphere(Vector3(0.1, 0.085, 0.15), Blocks.material("haunted_velvet_green"), 16), Vector3(0, 0.032, 0.05), one)
	fuse(_pair)
	handle("Try on the slippers", Vector3(0.3, 0.14, 0.32), Vector3(0, 0.07, 0), func(_player: Player) -> void:
		sound("rustle", Vector3.ZERO, -16.0)
		Captions.say(self, "Warm. You take them off again." if place % 2 == 0 else "Both left feet. They were not, before."), _pair)
	HauntedHouse.behind_back(self, 12.0, Vector3(0, 0.05, 0), func() -> void:
		place = (place + 1) % TURNS.size()
		_pair.position = TURNS[place][0]
		_pair.rotation.y = TURNS[place][1])
