class_name MobyDeepBottle
extends Prop
## A bottle that got as far as it was going, and its letter.

@export var text := ""


func _ready() -> void:
	MobyDeep.add(self, "bottle", MobyDeep.thing(0.8), Vector3(0.02, 0.04, -0.17), Vector3(4, 12, 0))
	var letter := Document.new()
	letter.name = "Document"
	letter.text = text
	letter.position = Vector3(0, 0.125, 0.08)
	letter.rotation_degrees = Vector3(6, 7, 0)
	add_child(letter)
