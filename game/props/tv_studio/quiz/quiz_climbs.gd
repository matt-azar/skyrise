extends Prop
## The board of high climbs behind the podiums.

var _names: Array[Label3D] = []
var _floors: Array[Label3D] = []


func _ready() -> void:
	QuizSet.join(self, &"quiz_climbs_board")
	words("HIGH CLIMBS", 0.24, Vector3(0, 2.86, 0.07), Color("#ffb070"), "deco")
	for i: int in QuizSet.ROWS:
		var y := 2.46 - i * 0.165
		words(str(i + 1), 0.1, Vector3(-0.83, y, 0.07), QuizSet.MUSTARD, "bold")
		for column: Array in [[-0.66, HORIZONTAL_ALIGNMENT_LEFT, _names], [0.88, HORIZONTAL_ALIGNMENT_RIGHT, _floors]]:
			var label := words("", 0.12, Vector3(column[0], y, 0.07), QuizSet.CREAM, "bold")
			label.horizontal_alignment = column[1]
			(column[2] as Array[Label3D]).append(label)
	var frame: Array[Vector3] = [Vector3(-1.08, 0.72, 0.06), Vector3(-1.08, 3.08, 0.06), Vector3(1.08, 3.08, 0.06), Vector3(1.08, 0.72, 0.06), Vector3(-1.08, 0.72, 0.06)]
	QuizSet.bulbs(self, QuizSet.along(frame, 0.16), Color("#ffd9a0"), 0.05)
	remember()
	quiz_climbs()


func quiz_climbs() -> void:
	var rows := QuizSet.climbs()
	for i: int in QuizSet.ROWS:
		var known := i < rows.size()
		var tint := QuizSet.COLORS[1] if known and rows[i][0] == "YOU" else QuizSet.CREAM
		_names[i].text = String(rows[i][0]) if known else ""
		_floors[i].text = QuizSet.floor_name(int(rows[i][1])) if known else ""
		_names[i].modulate = tint
		_floors[i].modulate = tint


func capture() -> Variant:
	return true


func restore(_state: Variant) -> void:
	quiz_climbs()
