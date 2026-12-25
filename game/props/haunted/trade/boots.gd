class_name HauntedBoots
extends HauntedProp
## Four pairs of boots under a bench, toes to the wall. Once in a long while the
## smallest pair is found facing the room.

const SIZES: Array[float] = [1.05, 1.0, 0.9, 0.62]

var _pairs: Array[Node3D] = []


func _ready() -> void:
	for i: int in SIZES.size():
		var pair := pivot(Vector3(-0.45 + i * 0.3, 0.005, 0.2))
		var boots := art_model("haunted_boots", Vector3.ZERO, pair)
		boots.scale = Vector3.ONE * SIZES[i]
		dye(pair, "leather", Color("2a2422") if i != 2 else Color("6a4630"))
		pair.rotation.y = PI
		_pairs.append(pair)
	handle("Straighten the boots", Vector3(1.2, 0.26, 0.3), Vector3(0, 0.14, 0.2), func(_by: Player) -> void: straighten())
	HauntedHouse.behind_back(self, 330.0, Vector3(0, 0.3, 0.3), turn_around)


func turn_around() -> void:
	var house := HauntedHouse.of(self)
	if house == null or house.is_at_peace() or house.distance(global_position) > 16.0:
		return
	_pairs[3].rotation.y = 0.0


func straighten() -> void:
	sound("haunted_trade_hoof", Vector3(0, 0.1, 0.2), -12.0, 0.7)
	_pairs[3].rotation.y = PI
