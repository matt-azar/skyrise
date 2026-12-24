class_name HauntedWatcher
extends Prop
## A skull in a niche that turns to look after whoever walks by, a little late.

const NOTICES := 3.6
const TURN := 1.25 # As far as it can see from its niche.

var _skull: Node3D
var _late := 0.0
var _facing := 0.0


func _ready() -> void:
	_skull = pivot(Vector3.ZERO)
	HauntedUnder.statue(self, "skull", "haunted_bone", Vector3.ZERO, _skull).material_override = HauntedBones.bone()
	handle("Turn it away", Vector3(0.2, 0.24, 0.22), Vector3(0, 0.1, 0.03), func(_by: Player) -> void:
		_face(PI if absf(_facing) < 2.0 else 0.0, 0.5)
		_late = -4.0)


func _process(delta: float) -> void:
	var house := HauntedHouse.of(self)
	if house == null or house.distance(global_position) > NOTICES:
		return
	_late += delta
	if _late < 0.9:
		return
	_late = randf_range(-0.5, 0.2)
	var way := to_local(house.player().global_position)
	var wanted := clampf(atan2(way.x, way.z), -TURN, TURN)
	if absf(angle_difference(_facing, wanted)) > 0.22:
		_face(wanted, 0.35)


func _face(to: float, seconds: float) -> void:
	_facing = to
	sound("haunted_under_rattle", Vector3.ZERO, -20.0, randf_range(0.8, 1.2))
	create_tween().tween_property(_skull, ^"rotation:y", to, seconds).set_trans(Tween.TRANS_SINE)
