class_name HauntedBoots
extends HauntedProp
## Four pairs of boots under a bench, toes to the wall. Turn your back and they
## face the room. One pair is always a step farther out than before.

const SIZES: Array[float] = [1.05, 1.0, 0.9, 0.62]

var _pairs: Array[Node3D] = []
var _are_turned := false
var _steps := 0


func _ready() -> void:
	for i: int in SIZES.size():
		var pair := pivot(Vector3(-0.45 + i * 0.3, 0.005, 0.2))
		for side: float in [-1.0, 1.0]:
			_boot(pair, Vector3(side * 0.055 * SIZES[i], 0, 0), SIZES[i], "#15110f r0.4" if i != 2 else "#3a2418 r0.55")
		HauntedJoin.merge(pair)
		pair.rotation.y = PI
		_pairs.append(pair)
	handle("Straighten the boots", Vector3(1.2, 0.26, 0.3), Vector3(0, 0.14, 0.2), func(_by: Player) -> void: straighten())
	HauntedHouse.behind_back(self, 8.0, Vector3(0, 0.3, 0.3), turn_around)


## Toes toward +Z.
func _boot(parent: Node3D, at: Vector3, size: float, leather: String) -> void:
	var shaft := part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.034, 0.02), Vector2(0.036, 0.06), Vector2(0.034, 0.1), Vector2(0.044, 0.2), Vector2(0.046, 0.25), Vector2(0.042, 0.25), Vector2(0.03, 0.12), Vector2(0, 0.1)]), Blocks.material(leather), 14, Vector2(1.0, 1.15)), at + Vector3(0, 0, -0.05 * size), parent)
	shaft.scale = Vector3.ONE * size
	part(HauntedShapes.sphere(Vector3(0.078, 0.085, 0.2) * size, Blocks.material(leather), 14), at + Vector3(0, 0.048, 0.025) * size, parent)
	rounded(Vector3(0.076, 0.016, 0.2) * size, 0.006, at + Vector3(0, 0.01, 0.022) * size, "#0a0807 r0.8", parent)
	rounded(Vector3(0.066, 0.03, 0.06) * size, 0.006, at + Vector3(0, 0.015, -0.058) * size, "#0a0807 r0.8", parent)


func turn_around() -> void:
	var house := HauntedHouse.of(self)
	if house == null or house.is_at_peace() or house.distance(global_position) > 16.0:
		return
	if _are_turned and _steps >= 2:
		return
	_are_turned = true
	_steps += 1
	for i: int in _pairs.size():
		_pairs[i].rotation.y = 0.0
	_pairs[3].position.z = 0.2 + _steps * 0.16


func straighten() -> void:
	sound("haunted_trade_hoof", Vector3(0, 0.1, 0.2), -12.0, 0.7)
	_are_turned = false
	_steps = 0
	for i: int in _pairs.size():
		_pairs[i].rotation.y = PI
		_pairs[i].position.z = 0.2
	Captions.say(self, "Toes to the wall. For now.")
