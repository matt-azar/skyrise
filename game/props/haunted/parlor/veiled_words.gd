extends Prop
## Handwriting on a wall that only the spirit lantern shows. The origin is on the wall.

@export var text := ""
@export var height := 0.09
@export var lean := 0.0


func _ready() -> void:
	var line := pivot(Vector3(0, 0, 0.012))
	line.rotation_degrees.z = lean
	var label := words(text, height, Vector3.ZERO, Color(0.66, 1.0, 0.84), "hand", line)
	label.shaded = false
	label.line_spacing = -14.0
	HauntedVeil.over(line)
