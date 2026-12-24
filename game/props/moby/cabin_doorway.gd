class_name MobyCabinDoorway
extends Prop
## Hangs a blinded door in a gap in the wall. The door keeps its own state.

@export var width := 0.75
@export var height := 2.05
@export var one_way := false
@export var paint := "moby_white_loose"


func _ready() -> void:
	var door := MobyCabinDoor.new()
	door.name = "Door"
	door.width = width
	door.height = height
	door.paint = paint
	door.one_way = one_way
	add_child(door)
