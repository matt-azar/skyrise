class_name CathedralNaveFontBook
extends Prop
## The register of names by the font. The damp gets into it, and the letters wander. The player
## lifts them one at a time and sets them back in order.

const DATA := "res://data/cathedral/nave_font.json"
const INK := Color("2a2a48")

var entries: Array = []
var letters: Array[String] = [] ## The names as they stand now.
var row := 0
var place := 0
var held := false

var _station: PropStation
var _leaves: CathedralNaveLeaves


func _ready() -> void:
	remember()
	entries = Building.read_json(DATA).entries
	for entry: Dictionary in entries:
		letters.append(entry.stands)
	var slope := pivot(Vector3(0, 1.043, 0))
	slope.rotation_degrees.x = 22.0
	_leaves = CathedralNaveLeaves.make(slope, Vector3.ZERO, Vector2(0.56, 0.40), _paint, "#4a2c1e r0.6")
	_station = station("Mend the names", "[A] [D]  Choose a letter    [Space]  Lift it, and set it down    [W] [S]  Another name    [Esc]  Step away",
			Vector3(0.6, 0.35, 0.5), Vector3(0, 1.12, 0.0), Vector3(0, 1.60, 0.36), Vector3(0, 1.055, 0.015))
	_station.field_of_view = 58.0
	_station.began.connect(func() -> void:
		if is_mended():
			Captions.say(self, "Every name is in order. The ink is dry.", 3.0)
		_leaves.redraw())
	_station.finished.connect(func() -> void:
		held = false
		_leaves.redraw())
	_station.pressed.connect(_on_pressed)


func is_right(i: int) -> bool:
	return letters[i] == String(entries[i].name)


func is_mended() -> bool:
	return range(entries.size()).all(is_right)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		step(1)
	elif event.is_action_pressed(&"left"):
		step(-1)
	elif event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		lift()
	elif event.is_action_pressed(&"forward"):
		choose(row - 1)
	elif event.is_action_pressed(&"back"):
		choose(row + 1)


func choose(new_row: int) -> void:
	if held:
		return
	row = posmod(new_row, entries.size())
	place = mini(place, letters[row].length() - 1)
	sound("page", _station.position, -20.0, 1.4)
	_leaves.redraw()


## Moves along the name, and takes the lifted letter with it.
func step(by: int) -> void:
	var to := place + by
	if to < 0 or to >= letters[row].length():
		return
	if held:
		var here := letters[row][place]
		var there := letters[row][to]
		letters[row][place] = there
		letters[row][to] = here
	place = to
	sound("cathedral_nave_letter", _station.position, -14.0, 1.0 + 0.04 * place)
	_leaves.redraw()


func lift() -> void:
	if is_right(row) and not held:
		sound("cathedral_nave_letter", _station.position, -18.0, 0.7)
		return
	held = not held
	sound("cathedral_nave_letter", _station.position, -10.0, 1.25 if held else 0.9)
	if not held and is_right(row):
		sound("cathedral_nave_ink", _station.position, -6.0, 1.0 + 0.05 * row)
		remember()
		if is_mended():
			Captions.say(self, "All of them, in order. They seem relieved.", 4.0)
			Cathedral.keep(self, "font")
		else:
			for i: int in range(1, entries.size()):
				if not is_right((row + i) % entries.size()):
					row = (row + i) % entries.size()
					place = 0
					break
	_leaves.redraw()


func _paint(on: Control) -> void:
	CathedralNaveLeaves.fill(on)
	var half := on.size.x / 2.0
	CathedralNaveLeaves.write(on, "Names given at this font", Vector2(60, 34), half - 120, "serif_bold", 36, Color("7a2a22"), HORIZONTAL_ALIGNMENT_CENTER)
	CathedralNaveLeaves.write(on, "The damp gets in, and they wander.", Vector2(half + 60, 38), half - 120, "hand", 40, INK, HORIZONTAL_ALIGNMENT_CENTER)
	for i: int in entries.size():
		var entry: Dictionary = entries[i]
		var x := 64.0 if i < 3 else half + 60.0
		var y := 112.0 + (i % 3) * 292.0
		var mine := _station != null and _station.in_use() and i == row
		CathedralNaveLeaves.write(on, entry.year, Vector2(x, y), 200, "serif", 30, Color("5a4c3c"))
		if is_right(i):
			CathedralNaveLeaves.write(on, "in order", Vector2(x + 360, y), half - 490, "serif_italic", 28, Color("4a6a4c"), HORIZONTAL_ALIGNMENT_RIGHT)
		var wide := minf((half - 130.0) / letters[i].length(), 74.0)
		for n: int in letters[i].length():
			var at := Vector2(x + n * wide, y + 40)
			var up := mine and n == place
			if up:
				on.draw_rect(Rect2(at + Vector2(0, -2.0 if not held else -14.0), Vector2(wide - 4.0, 82)), Color(0.12, 0.25, 0.58, 0.45 if held else 0.18))
			var face := Lettering.font("serif_bold")
			# Letters that have wandered don't stand quite straight.
			var lean := 0.0 if is_right(i) else sin(n * 2.3 + i) * 7.0
			on.draw_string(face, at + Vector2(0, 62.0 + lean - (12.0 if up and held else 0.0)), letters[i][n], HORIZONTAL_ALIGNMENT_CENTER, wide, 60, INK)
		on.draw_line(Vector2(x, y + 126), Vector2(x + half - 130, y + 126), Color("b7a988"), 2.0)
		CathedralNaveLeaves.write(on, entry.note, Vector2(x, y + 136), half - 130, "serif_italic", 32, Color("3a322a"))


func capture() -> Variant:
	return {"letters": letters}


func restore(state: Variant) -> void:
	var saved: Array = (state as Dictionary).get("letters", [])
	for i: int in mini(saved.size(), entries.size()):
		if String(saved[i]).length() == letters[i].length():
			letters[i] = saved[i]
	_leaves.redraw()
