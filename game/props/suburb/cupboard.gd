class_name SuburbCupboard
extends "res://game/props/hinged.gd"
## A cupboard, closet, oven or refrigerator with a sculpted front.

## Its file, then the names of its parts.
@export var front := "kitchen/fronts wide"


func _ready() -> void:
	super()
	for child: Node in _hinge.get_children():
		if child is MeshInstance3D:
			child.free()
	var middle := -(_hinge.position - at)
	var ids := front.split(" ")
	for id: String in ids.slice(1):
		var made := part(SuburbKit.mesh(ids[0], id), middle, _hinge)
		if right and id != "fridge": # A front that hinges on its right is the same one upside down.
			made.rotation.z = PI


## What turns, for things that hang on the door.
func leaf() -> Node3D:
	return _hinge
