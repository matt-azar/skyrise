extends HauntedSleep
## Carpet slippers beside the guest bed. They may be found facing another way.

const TURNS: Array[Array] = [[Vector3(0, 0, 0), 0.0], [Vector3(-0.1, 0, -0.55), 2.6], [Vector3(-0.5, 0, -1.1), 2.1], [Vector3(0.05, 0, 0.1), 3.14]]

var place := 0

var _pair: Node3D


func _ready() -> void:
	_pair = pivot(Vector3.ZERO)
	HauntedProp.bring("clothes_slippers", Vector3.ZERO, _pair)
	handle("Try on the slippers", Vector3(0.3, 0.14, 0.32), Vector3(0, 0.07, 0), func(_player: Player) -> void:
		sound("rustle", Vector3.ZERO, -16.0)
		Captions.say(self, "They are a size too small."), _pair)
	HauntedHouse.behind_back(self, 240.0, Vector3(0, 0.05, 0), func() -> void:
		place = (place + 1) % TURNS.size()
		_pair.position = TURNS[place][0]
		_pair.rotation.y = TURNS[place][1])
