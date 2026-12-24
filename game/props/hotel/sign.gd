extends Prop
## Gold words on black glass. A line that starts with "<" or ends with ">" gets an
## arrow on that side. The origin is the middle, on the wall.

@export_multiline var text := ""
@export var width := 0.7
## Hangs from the ceiling by two rods and reads from both sides.
@export var hanging := false

const LINE := 0.105
const INK := Color(0.93, 0.76, 0.44)


func _ready() -> void:
	var lines := text.split("\n")
	var tall := lines.size() * LINE + 0.07
	var middle := 0.0 if hanging else 0.012
	rounded(Vector3(width, tall, 0.024), 0.006, Vector3(0, 0, middle), "#15110f r0.3")
	for side: float in [-1.0, 1.0]:
		box(Vector3(width + 0.03, 0.014, 0.03), Vector3(0, side * (tall / 2.0 + 0.004), middle), "hotel_gold")
		box(Vector3(0.014, tall + 0.02, 0.03), Vector3(side * (width / 2.0 + 0.006), 0, middle), "hotel_gold")
		if hanging:
			cylinder(0.007, 1.0, Vector3(side * width * 0.38, tall / 2.0 + 0.5, 0), "hotel_brass")
	for face: float in ([1.0, -1.0] if hanging else [1.0]):
		for i: int in lines.size():
			var y := tall / 2.0 - 0.035 - LINE * (i + 0.5)
			_line(lines[i], Vector3(0, y, middle + face * 0.0128), face)


func _line(line: String, at: Vector3, face: float) -> void:
	var way := -1.0 if line.begins_with("<") else 1.0 if line.ends_with(">") else 0.0
	var label := words(line.trim_prefix("<").trim_suffix(">").strip_edges(), LINE * 0.62, at, INK, "deco")
	label.double_sided = false
	if face < 0.0:
		label.rotation.y = PI
	if way == 0.0:
		return
	var edge := way * (width / 2.0 - 0.05)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if way < 0.0 else HORIZONTAL_ALIGNMENT_RIGHT
	label.position.x = edge - way * 0.075
	var arrow := words("←" if way < 0.0 else "→", LINE * 0.85, at + Vector3(edge, 0.012, 0), INK, "serif")
	arrow.double_sided = false
