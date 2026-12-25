extends Prop
## A loudspeaker horn. The public address system speaks from the nearest one.


func _ready() -> void:
	add_to_group(&"lab_front_horns")
