extends Prop
## The guestbook in the foyer. Anyone can read it, and sign it.

const LONGEST := 22
const LINES := 9
const PEN := Color("22305c")
const VISITORS: Array[Array] = [
	["Oct 2", "The Harlows", "Such a view!"],
	["Oct 2", "M. Ferrant", "Marvelous ice"],
	["Oct 9", "Cora & Teddy", "Danced till dawn"],
	["Oct 9", "Dr. A. Quill", "The stairs won"],
	["Oct 16", "The Harlows", "Quieter tonight"],
	["Oct 16", "Ivy", "Just stepped out"],
	["Oct 23", "M. Ferrant", "Only the four of us?"],
	["Oct 30", "Ivy", "Back in a minute"],
	["Nov 6", "Ivy", "On my way up"],
]

## Names signed here, newest last. "Ivy" gets in between visits.
var signed: Array[String] = []

var _place: PropStation
var _rows: Array[Array] = [] # Labels on the right-hand page.
var _typing := ""


func _ready() -> void:
	remember()
	for i: int in LINES:
		_row(-0.105, i, VISITORS[i])
		_rows.append(_row(0.105, i, ["", "", ""]))
	words("VISITORS", 0.011, _flat(-0.105, -0.122), Color("7a5a24"), "deco").rotation.x = -PI / 2.0
	words("1931", 0.011, _flat(0.105, -0.122), Color("7a5a24"), "deco").rotation.x = -PI / 2.0
	var pen := pivot(Vector3(0.27, 0.02, 0.06))
	pen.rotation.y = 0.5
	cylinder(0.005, 0.15, Vector3.ZERO, "#1f4034 r0.2", pen).rotation.x = PI / 2.0
	cylinder(0.0035, 0.03, Vector3(0, 0, -0.085), "pent_brass", pen).rotation.x = PI / 2.0
	_place = station("Read the guestbook", "Type your name      [Enter]  Sign      [Esc]  Leave",
			Vector3(0.46, 0.08, 0.32), Vector3(0, 0.03, 0), Vector3(0, 0.34, 0.15), Vector3(0, 0.01, 0.008))
	_place.pressed.connect(_typed)
	_place.finished.connect(func() -> void:
		_typing = ""
		_show())
	_show()


func capture() -> Variant:
	return signed.duplicate()


func restore(state: Variant) -> void:
	signed.assign(state)
	if not signed.is_empty() and signed.back() != "Ivy":
		signed.append("Ivy") # While nobody was looking.
	_show()


func sign_as(name_typed: String) -> void:
	var tidy := name_typed.strip_edges().left(LONGEST)
	if tidy.is_empty():
		return
	signed.append(tidy)
	while signed.size() > LINES * 4: # A book has only so many pages.
		signed.pop_front()
	sound("penthouse_pen", Vector3(0.1, 0.03, 0), -6.0, randf_range(0.95, 1.08))
	fact("guestbook")
	_show()


func _typed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.is_pressed():
		return
	match key.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			sign_as(_typing)
			_typing = ""
		KEY_BACKSPACE:
			_typing = _typing.left(-1)
		_:
			if key.unicode >= 32 and key.unicode != 127 and _typing.length() < LONGEST:
				_typing += char(key.unicode)
	_show()


func _show() -> void:
	# Leave the last line free for the next name.
	var shown := signed.slice(maxi(signed.size() - LINES + 1, 0))
	for i: int in LINES:
		var row: Array = ["", "", ""]
		if i < shown.size():
			var again: bool = shown[i] == "Ivy" and i > 0
			row = ["Tonight", shown[i], "You just missed me" if again else ""]
		elif i == shown.size():
			row = ["Tonight" if not _typing.is_empty() else "", _typing + ("_" if _place != null and _place.in_use() else ""), ""]
		for j: int in 3:
			(_rows[i][j] as Label3D).text = row[j]


func _flat(x: float, z: float) -> Vector3:
	return Vector3(x, 0.0255, z)


## A ruled line with a date, a name and a remark under it.
func _row(x: float, i: int, text: Array) -> Array:
	var z := -0.095 + i * 0.0255
	box(Vector3(0.185, 0.0004, 0.0006), _flat(x, z + 0.012), "#b8a888 r1")
	var labels: Array = []
	for part_of: Array in [[-0.09, 0.0105, "7a6a50"], [-0.055, 0.015, ""], [0.092, 0.0115, ""]]:
		var ink := PEN if part_of[2] == "" else Color(part_of[2] as String)
		var label := words(text[labels.size()], part_of[1], _flat(x + float(part_of[0]), z + (0.0 if labels.size() < 2 else 0.0055)), ink, "hand")
		label.rotation.x = -PI / 2.0
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if labels.size() < 2 else HORIZONTAL_ALIGNMENT_RIGHT
		labels.append(label)
	return labels
