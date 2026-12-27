class_name CathedralBellsBoard
extends Prop
## A painted board on the wall: black, with gilt letters. The origin is its middle, and it faces +Z.

## [words, height, gap under it], from the top. A list of words is a row, set at `stops`.
@export var lines: Array = []
@export var stops: Array = [] ## Where the columns begin, from the middle
@export var wide := 1.1
@export var tall := 1.0

const GOLD := Color("d2a550")


func _ready() -> void:
	var y := tall / 2.0 - 0.10
	for line: Array in lines:
		var letters := float(line[1])
		if line[0] is Array:
			for i: int in (line[0] as Array).size():
				var cell := _write(str(line[0][i]), letters if i < 2 else letters * 0.7, Vector3(float(stops[i]), y - letters / 2.0, 0.032))
				cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		else:
			_write(str(line[0]), letters, Vector3(0, y - letters / 2.0, 0.032))
		y -= letters + float(line[2])
	var away := maxf(1.05, wide * 0.72)
	var look := station("Read the board", "", Vector3(wide, tall, 0.08), Vector3.ZERO, Vector3(0, 0.0, away), Vector3.ZERO)
	look.field_of_view = 62.0


func _write(text: String, letters: float, at: Vector3) -> Label3D:
	var label := words(text, letters, at, GOLD, "serif_bold" if letters > 0.04 else "serif")
	label.visibility_range_end = 16.0
	return label
