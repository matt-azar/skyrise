extends Prop
## Lettering for still things: each of `lines` is [text, x, y, z, height] with a font
## and a color after them if they are not typed in brown.

@export var lines: Array = []


func _ready() -> void:
	for line: Array in lines:
		var label := words(String(line[0]), float(line[4]), Vector3(line[1], line[2], line[3]),
				Color(String(line[6])) if line.size() > 6 else HospitalLab.INK, String(line[5]) if line.size() > 5 else "typed")
		label.line_spacing = -10.0
