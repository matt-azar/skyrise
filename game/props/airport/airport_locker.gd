class_name AirportLocker
extends "res://game/props/hinged.gd"
## A crew locker. Its door swings like any other, but is a model.


func _ready() -> void:
	super()
	for plain: Node in _hinge.find_children("*", "MeshInstance3D", false, false):
		plain.free()
	part(AirportKit.mesh("rooms/doors", "locker_door"), Vector3(door.x / 2.0, 0, 0), _hinge)
