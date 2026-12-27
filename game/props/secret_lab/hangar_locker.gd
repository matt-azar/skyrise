extends "res://game/props/hinged.gd"
## A steel locker. It opens as any hinged door does, but the door is a sculpted one.


func _ready() -> void:
	super()
	for plain: Node in _hinge.find_children("*", "MeshInstance3D", false, false):
		plain.free()
	LabHangarKit.model(_hinge, "locker_door")
