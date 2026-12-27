class_name CathedralNaveTablet
extends Prop
## A memorial on the wall. The words are in data/cathedral/nave_tablets.json. Each line is a size,
## compared with the others, and its text (none leaves a space), or two texts side by side. The lines are made as large
## as the slab allows and spread to leave the same margin all round.

const DATA := "res://data/cathedral/nave_tablets.json"
const CUT := Color("2b2620")
const MARGIN := 0.085
const FACE := 0.0405 ## The front of the slab.
const LEAD := 1.12 ## The height of a line, in letters.
const DOTS := 100

@export var who := ""
@export var slab: Array = [1.34, 1.04] ## Width and height, as TABLETS in tools/cathedral/nave_stone.py.


func _ready() -> void:
	var lines: Array = Building.read_json(DATA).get(who, [])
	var wide := float(slab[0]) - MARGIN * 2.0
	var tall := float(slab[1]) - MARGIN * 2.0
	var sum := 0.0
	var scale_up := INF
	for line: Array in lines:
		sum += float(line[0]) * LEAD
		for i: int in range(1, line.size()):
			var room := wide if line.size() == 2 else wide / 2.0 - 0.02
			scale_up = minf(scale_up, room / maxf(_width_of(line[i], float(line[0])), 0.001))
	scale_up = minf(scale_up, tall / sum)
	var gap := (tall - sum * scale_up) / maxi(lines.size() - 1, 1)
	var y := tall / 2.0
	for line: Array in lines:
		var size := float(line[0]) * scale_up
		y -= size * LEAD / 2.0
		for i: int in range(1, line.size()):
			var x := 0.0 if line.size() == 2 else wide * (0.25 if i == 2 else -0.25)
			if line[i] != "":
				_cut(line[i], size, Vector3(x, y, FACE), _face(float(line[0])))
		y -= size * LEAD / 2.0 + gap


static func _face(size: float) -> String:
	return "serif_bold" if size > 0.8 else "serif"


static func _width_of(text: String, size: float) -> float:
	return Lettering.font(_face(size)).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, DOTS).x / DOTS * size


func _cut(text: String, size: float, at: Vector3, font: String) -> void:
	words(text, size, at, CUT, font).visibility_range_end = 24.0
