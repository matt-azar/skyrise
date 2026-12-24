extends Prop
## A monitor speaker. Whatever is on the air comes out of the nearest one.


func _ready() -> void:
	add_to_group(RadioAir.MONITORS)
