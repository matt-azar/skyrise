extends Prop
## The scorecard beside Brandt's green: the best runs of putts in a row.

const NAMES: Array[Array] = [["I.V.", 26], ["H. Brandt", 11], ["M. Sloan", 9], ["G. Talley", 6], ["W. Pruitt", 2]]

var _lines: Array[Label3D] = []


func _ready() -> void:
	words("PUTTS IN A ROW", 0.03, Vector3(0, 0.155, 0.012), Color("7a2a22"), "serif_bold")
	words("Carpet rules. No mulligans.", 0.017, Vector3(0, 0.122, 0.012), Office80Brandt.INK, "typed")
	for i: int in 6:
		for side: int in 2:
			var line := words("", 0.036, Vector3(-0.125 + side * 0.25, 0.076 - i * 0.042, 0.012), Office80Brandt.HAND, "hand")
			line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if side == 1 else HORIZONTAL_ALIGNMENT_LEFT
			_lines.append(line)
		box(Vector3(0.26, 0.0008, 0.0006), Vector3(0, 0.057 - i * 0.042, 0.0112), "#9aa8b8 r0.9")
	words("D. Quill: declined.", 0.026, Vector3(0, -0.18, 0.012), Office80Brandt.HAND, "hand")
	Facts.fact_changed.connect(func(id: String, _value: Variant) -> void:
		if id.begins_with("office80.putting"):
			_write())
	_write()


func _write() -> void:
	var rows := NAMES.duplicate()
	var mine := int(Facts.value("office80.putting.best", 0))
	if mine > 0:
		rows.append(["You", mine])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) > int(b[1]) or int(a[1]) == int(b[1]) and a[0] == "You")
	for i: int in 6:
		var mine_here: bool = i < rows.size() and rows[i][0] == "You"
		_lines[i * 2].text = rows[i][0] if i < rows.size() else ""
		_lines[i * 2 + 1].text = str(rows[i][1]) if i < rows.size() else ""
		for side: int in 2:
			_lines[i * 2 + side].modulate = Color("a03020") if mine_here else Office80Brandt.HAND
