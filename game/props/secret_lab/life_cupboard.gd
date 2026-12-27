extends "res://game/props/hinged.gd"
## A wall cupboard of the life sciences rooms, with its own pressed steel door.


func _ready() -> void:
	super()
	for part_: Node in _hinge.get_children():
		if part_ is MeshInstance3D:
			part_.queue_free()
	# Turned over, the same door hangs on the right.
	MadeModel.add(_hinge, LabLife.MODELS, "cupboard_door", Vector3(0, 0.3 if right else -0.3, 0), Vector3(0, 0, 180.0 if right else 0.0))
