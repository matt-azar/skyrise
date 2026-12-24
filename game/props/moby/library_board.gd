extends Prop
## A painted board over the pictures.

@export var words_on := ""


func _ready() -> void:
	var label := words(words_on, 0.085, Vector3(0, 0, 0.0235), Color("d9b468"), "serif")
	label.shaded = true
	label.pixel_size = minf(label.pixel_size, 2.3 / maxf(label.font.get_string_size(words_on, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x, 1.0))
