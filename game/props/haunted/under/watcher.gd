class_name HauntedWatcher
extends Prop
## A skull in a niche. Now and then it has turned a little while nobody looked.

const TURN := 0.6 # As far as it turns by itself.
const SECONDS := 240.0

var _skull: Node3D
var _facing := 0.0


func _ready() -> void:
	_skull = pivot(Vector3.ZERO)
	HauntedUnder.statue(self, "skull", "haunted_bone", Vector3.ZERO, _skull).material_override = HauntedBones.bone()
	handle("Turn the skull", Vector3(0.2, 0.24, 0.22), Vector3(0, 0.1, 0.03), func(_by: Player) -> void:
		_face(PI if absf(_facing) < 2.0 else 0.0, 0.5))
	HauntedHouse.behind_back(self, SECONDS, Vector3(0, 0.1, 0), _shift)


func _shift() -> void:
	_facing = randf_range(-TURN, TURN)
	_skull.rotation.y = _facing


func _face(to: float, seconds: float) -> void:
	_facing = to
	sound("haunted_under_rattle", Vector3.ZERO, -20.0, randf_range(0.8, 1.2))
	create_tween().tween_property(_skull, ^"rotation:y", to, seconds).set_trans(Tween.TRANS_SINE)
