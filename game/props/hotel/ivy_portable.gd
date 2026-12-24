class_name HotelIvyPortable
extends Prop
## The case around Ivy's portable set.


func _ready() -> void:
	var glass := HotelIvySet.new()
	glass.position = Vector3(-0.04, 0.19, 0.122)
	add_child(glass)
	lamp(Vector3(0, 0.2, 0.35), Color("ffc070"), 0.35, 1.3)
