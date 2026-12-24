class_name LabLifeRecord
extends LabLife
## The blackboard over the bench, where every dish and what Specimen 9 made of it
## are written up. Nobody is ever seen writing on it.

const ROWS := 7
const COLUMNS: Array[Array] = [["Dish", -0.6, ""], ["Color", 0.17, "color"], ["Noise", 0.32, "noise"], ["Warmth", 0.48, "warmth"], ["Smell", 0.63, "smell"]]
const CHALK := Color("dfe3dc")

var _cells: Array[Label3D] = []


func _ready() -> void:
	var title := words("What 9 makes of its dinner", 0.052, Vector3(0, 0.335, 0.021), CHALK, "hand")
	title.shaded = false
	for i: int in COLUMNS.size():
		var head := words(COLUMNS[i][0], 0.031, Vector3(COLUMNS[i][1], 0.262, 0.021), Color("e8d59a"), "hand")
		var cell := words("", 0.036, Vector3(COLUMNS[i][1], 0.232, 0.021), CHALK, "hand")
		cell.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		cell.line_spacing = 4.0
		if i == 0:
			head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			cell.width = 1230.0
		_cells.append(cell)
	box(Vector3(1.4, 0.003, 0.001), Vector3(0, 0.24, 0.021), "#b9bdb4 r0.9")
	FloorManager.when_complete(_start)


func _start() -> void:
	var guest := nine()
	if guest == null:
		return
	guest.tasted.connect(func(_try: Dictionary) -> void:
		after(1.2, func() -> void:
			sound("lab_life_pencil", Vector3.ZERO, -14.0, 1.2)
			_write()))
	_write()


func _write() -> void:
	var guest := nine()
	var tries := guest.tries.slice(-ROWS)
	var lines: Array[PackedStringArray] = []
	for column: Array in COLUMNS:
		lines.append(PackedStringArray())
	if tries.is_empty():
		tries = [{"foods": ["beets"], "color": false, "noise": false, "warmth": false, "smell": true}, {"foods": ["coffee"], "color": false, "noise": false, "warmth": true, "smell": false}]
	for try: Dictionary in tries:
		lines[0].append(LabLifeFood.names(try.foods))
		for i: int in range(1, COLUMNS.size()):
			lines[i].append("yes" if bool(try.get(COLUMNS[i][2], false)) else "no")
	for i: int in COLUMNS.size():
		_cells[i].text = "\n".join(lines[i])
