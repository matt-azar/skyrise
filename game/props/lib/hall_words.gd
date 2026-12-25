extends Prop
## A brass plate over a wall of books that says which class it is.

@export var says := ""


func _ready() -> void:
	var label := words(says, 0.1, Vector3(0, 0.1, 0.0145), Color("e2c376"), "serif_bold")
	var long := label.font.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x * label.pixel_size
	label.pixel_size *= minf(1.0, 1.36 / long)
	label.visibility_range_end = 18.0
