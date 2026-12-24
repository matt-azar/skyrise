class_name CathedralRoofBats
extends Prop
## Bats asleep along a timber, which runs along X. They stir when somebody comes close, one of them
## has a yawn, and none of them ever leaves.

@export var count := 7
@export var spread := 0.9

var _bats: Array[Node3D] = []
var _time := 0.0
var _stirred := 0.0
var _next := 3.0


func _ready() -> void:
	var body := CathedralRoof.mesh("bat")
	for i: int in count:
		var at := Vector3((i / float(maxi(count - 1, 1)) - 0.5) * spread + 0.03 * sin(i * 7.0), 0, 0.02 * sin(i * 3.0))
		var bat := pivot(at)
		var node := part(body, Vector3.ZERO, bat)
		node.rotation.y = sin(i * 5.0) * 1.2
		node.scale = Vector3.ONE * (0.95 + 0.14 * sin(i * 2.0))
		node.visibility_range_end = 22.0
		_bats.append(bat)
	handle("Wish the bats good night", Vector3(spread + 0.2, 0.3, 0.3), Vector3(0, -0.1, 0), func(_player: Player) -> void:
		_stirred = 1.0
		sound("cathedral_roof_bat", Vector3.ZERO, -8.0)
		Captions.say(self, "A rustle, and one very small reply.", 3.0))
	MobyCraft.only_near(self, 6.0, func(near: bool) -> void:
		if near:
			_stirred = 0.6)


func _process(delta: float) -> void:
	_time += delta
	_stirred = move_toward(_stirred, 0.0, delta * 0.25)
	_next -= delta
	if _next < 0.0:
		_next = randf_range(6.0, 15.0)
		_stirred = maxf(_stirred, 0.35)
		sound("cathedral_roof_bat", Vector3.ZERO, -18.0, randf_range(0.95, 1.2))
	for i: int in _bats.size():
		var wakes := maxf(_stirred - 0.12 * fmod(i * 0.77, 1.0), 0.0)
		_bats[i].rotation = Vector3(0.02 * sin(_time * 0.9 + i), 0, 0.03 * sin(_time * 0.7 + i * 2.0)) + Vector3(sin(_time * 23.0 + i * 3.0), 0, sin(_time * 19.0 + i)) * 0.16 * wakes
