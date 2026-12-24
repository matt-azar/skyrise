class_name DeepSign
extends Prop
## A painted board on the wall, facing +Z, with one line for each place.

@export var text := "QUAY"
@export var high := 0.11


func _ready() -> void:
	var lines := text.split("\n")
	var longest := 0
	for line: String in lines:
		longest = maxi(longest, line.length())
	var size := Vector2(longest * high * 0.62 + 0.16, lines.size() * high * 1.35 + 0.1)
	box(Vector3(size.x + 0.05, size.y + 0.05, 0.02), Vector3(0, 0, 0.01), "deep_wood_own")
	box(Vector3(size.x, size.y, 0.024), Vector3(0, 0, 0.013), "#d9cfb2 r0.7")
	for i: int in lines.size():
		var label := words(lines[i], high, Vector3(0, size.y / 2.0 - 0.05 - (i + 0.5) * high * 1.35, 0.027), Color("26221c"), "serif_bold")
		label.visibility_range_end = 26.0
