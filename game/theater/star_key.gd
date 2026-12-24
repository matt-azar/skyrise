class_name StarKey
extends Prop
## A key switch for the ceiling of the auditorium. The manager's key turns it,
## and stars fall.

const TURN := deg_to_rad(80)

var _lock: Node3D


func _ready() -> void:
	words("STARS", 0.03, Vector3(0, 0.07, 0.022), Color(0.1, 0.06, 0.03), "deco")
	_lock = pivot(Vector3(0, -0.01, 0.022))
	cylinder(0.026, 0.012, Vector3.ZERO, "chrome", _lock).rotation.x = PI / 2.0
	box(Vector3(0.005, 0.026, 0.003), Vector3(0, 0, 0.007), "plastic_black", _lock)
	handle("Stars (needs a key)", Vector3(0.18, 0.24, 0.1), Vector3(0, 0, 0.03), func(_by: Player) -> void: _use())
	Blocks.light_from_probes(self)


func _use() -> void:
	var sky := get_tree().get_first_node_in_group(StarCeiling.GROUP) as StarCeiling
	if sky == null or not Hands.has(self, "master_key"):
		sound("switch", _lock.position, -16.0, 0.6)
		return
	sound("switch", _lock.position, -8.0, 0.8)
	sky.fall()
	var tween := create_tween()
	tween.tween_property(_lock, "rotation:z", -TURN, 0.15)
	tween.tween_property(_lock, "rotation:z", 0.0, 0.3).set_delay(1.0)
