extends Prop
## Words painted on a wall by hand, or scratched. The middle of the first line is at the origin.

@export var text := ""
@export var height := 0.2
@export var color := Color("8c1f17")
@export var font := "serif_bold"
## Degrees, for a hand that couldn't keep level.
@export var turn := 0.0


func _ready() -> void:
	var label := RomeStreet.paint(words(text, height, Vector3(0, 0, 0.012 if font != "hand" else 0.004), color, font))
	label.line_spacing = -10.0
	label.rotation.z = deg_to_rad(turn)
	label.visibility_range_end = 18.0
