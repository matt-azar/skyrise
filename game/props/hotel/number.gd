extends Prop
## A brass plate with a room's number.

@export var text := ""


func _ready() -> void:
	if not text.is_empty():
		words(text, 0.056, Vector3(0, 0.002, 0.0098), Color(0.93, 0.76, 0.44), "deco")
