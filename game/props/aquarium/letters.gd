extends Prop
## Raised letters on a wall. The origin is the middle of the first line.

@export var text := ""
@export var height := 0.2
@export var color := "#c79a52"
@export var font := "sign"
## Meters before a line breaks. 0 never breaks it.
@export var width := 0.0
@export var align_left := false


func _ready() -> void:
	var label := words(text, height, Vector3(0, 0, 0.012), Color(color), font)
	label.shaded = false
	if width > 0.0:
		label.width = width / label.pixel_size
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if align_left:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
