class_name HotelPlaque
extends Prop
## Engraved words on a small plate, such as the one under the portrait.

@export var lines := "AUGUSTUS EVENHOLM\nBorn 1869.  Painted 1931."
@export var height := 0.027


func _ready() -> void:
	var made := words(lines, height, Vector3(0, 0, 0.0065), Color("d8b868"), "serif_bold")
	made.line_spacing = -8.0
