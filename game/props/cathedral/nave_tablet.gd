extends Prop
## A memorial on the wall. The words are in data/cathedral/nave_tablets.json: each line is a size
## in meters and its text.

const DATA := "res://data/cathedral/nave_tablets.json"
const CUT := Color("3a332a")

@export var who := ""
@export var pale := false ## Pale letters, on slate.


func _ready() -> void:
	var lines: Array = Building.read_json(DATA).get(who, [])
	var tall := 0.0
	for line: Array in lines:
		tall += float(line[0]) * 1.14 * 1.45
	var y := tall / 2.0
	for line: Array in lines:
		var size := float(line[0]) * 1.14
		y -= size * 0.72
		var label := words(line[1], size, Vector3(0, y, 0.0475), Color("cfc8b4") if pale else CUT, "serif_bold" if size > 0.045 else "serif")
		label.visibility_range_end = 14.0
		y -= size * 0.73
