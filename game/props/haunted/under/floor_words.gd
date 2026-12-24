class_name HauntedFloorWords
extends HauntedMark
## Words cut into the floor, read from +Z.


func _ready() -> void:
	super()
	(get_child(0) as Node3D).rotation.x = -PI / 2.0
	(get_child(0) as Node3D).position = Vector3.ZERO
