class_name DinerYardCrossword
extends Prop
## Dot's crossword, from that morning's paper. She has all but one word, which is
## Russian for fellow traveler. The player may write it in.

const PIXELS := Vector2i(620, 780)
const WORD := "SPUTNIK"
const ROW := 3
const CELL := 62.0
const CORNER := Vector2(94, 118)
## What Dot wrote: her words, by column and row.
const HERS: Dictionary[Vector2i, String] = {
	Vector2i(0, 0): "P", Vector2i(1, 0): "A", Vector2i(2, 0): "N", Vector2i(0, 1): "I", Vector2i(0, 2): "E", Vector2i(0, 3): "S",
	Vector2i(3, 1): "M", Vector2i(3, 2): "O", Vector2i(3, 3): "T", Vector2i(3, 4): "E", Vector2i(3, 5): "L", Vector2i(4, 5): "I", Vector2i(5, 5): "T",
	Vector2i(6, 2): "S", Vector2i(6, 3): "K", Vector2i(6, 4): "Y"}
const NUMBERS: Dictionary[Vector2i, String] = {Vector2i(0, 0): "1", Vector2i(3, 1): "2", Vector2i(6, 2): "3", Vector2i(0, 3): "4", Vector2i(3, 5): "5"}

var letters: Array = ["", "", "", "", "", "", ""]
var at := 1
var is_solved := false

var _sheet: ManagerSheet
var _station: PropStation


func _ready() -> void:
	remember()
	for i: int in 7:
		letters[i] = HERS.get(Vector2i(i, ROW), "")
	_sheet = DinerYard.page(self, PIXELS, Vector2(0.2, 0.2516), Vector3(0, 0.0055, 0), Vector3(-90, 0, 0), _paint, 0.16)
	var pencil := BowlingAssembly.new()
	pencil.cylinder(0.0038, 0.15, Vector3(0.13, 0.005, 0.02), "#e0b040 r0.5", Vector3(90, 14, 0), 6)
	pencil.cylinder(0.004, 0.012, Vector3(0.149, 0.005, 0.1), "#c06a6a r0.8", Vector3(90, 14, 0), 8)
	part(pencil.build(), Vector3.ZERO)
	_station = station("Look at Dot's crossword", "[A-Z]  Write      [Backspace]  Rub out      [Esc]  Put it down", Vector3(0.3, 0.06, 0.28), Vector3(0.02, 0.03, 0), Vector3(0, 0.34, 0.1), Vector3(0, 0, 0))
	_station.field_of_view = 48.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_sheet_again)
	_station.finished.connect(_sheet_again)


func _sheet_again() -> void:
	_sheet.redraw()


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or is_solved:
		return
	if key.keycode == KEY_BACKSPACE:
		rub_out()
	elif key.unicode >= 65 and key.unicode <= 90 or key.unicode >= 97 and key.unicode <= 122:
		write(String.chr(key.unicode).to_upper())


func write(letter: String) -> void:
	if at > 6 or is_solved:
		return
	letters[at] = letter
	sound("diner_yard_pencil", Vector3.ZERO, -18.0, 1.7)
	at += 1
	while at <= 6 and HERS.has(Vector2i(at, ROW)):
		at += 1
	if "".join(PackedStringArray(letters)) == WORD:
		is_solved = true
		Captions.say(self, "It fits. The paper was printed this morning.")
		fact("diner_crossword")
	_sheet.redraw()


func rub_out() -> void:
	var back := at - 1
	while back >= 0 and HERS.has(Vector2i(back, ROW)):
		back -= 1
	if back >= 0:
		at = back
		letters[at] = ""
		_sheet.redraw()


func capture() -> Variant:
	return {"letters": letters, "at": at, "solved": is_solved}


func restore(state: Variant) -> void:
	letters = (state.get("letters", letters) as Array).duplicate()
	at = int(state.get("at", 1))
	is_solved = bool(state.get("solved", false))
	_sheet.redraw()


func _paint(on: Control) -> void:
	var ink := DinerYard.INK
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Color("ddd5bf"))
	DinerYard.write(on, "CROSSWORD", Vector2(30, 62), 48, ink, "serif_bold")
	DinerYard.write(on, "The Orrin County Ledger     Friday, October 4, 1957", Vector2(30, 92), 17, ink, "serif")
	for row: int in 6:
		for column: int in 7:
			var cell := Vector2i(column, row)
			var spot := Rect2(CORNER + Vector2(cell) * CELL, Vector2.ONE * CELL)
			var is_open := row == ROW or HERS.has(cell)
			on.draw_rect(spot, Color("f0ead8") if is_open else Color("2a2a2c"))
			on.draw_rect(spot, ink, false, 2.0)
			if NUMBERS.has(cell):
				DinerYard.write(on, NUMBERS[cell], spot.position + Vector2(4, 16), 15, ink, "serif")
			var letter: String = String(letters[column]) if row == ROW else String(HERS.get(cell, ""))
			var is_hers := HERS.has(cell)
			DinerYard.write(on, letter, spot.position + Vector2(CELL / 2.0, 50), 50, Color("35406a") if is_hers else Color("8a3a2a"), "hand", HORIZONTAL_ALIGNMENT_CENTER, CELL)
			if row == ROW and column == at and not is_solved and _station != null and _station.in_use():
				on.draw_rect(spot.grow(-4), Color("b5302a"), false, 3.0)
	var y := 532.0
	for clue: Array in [["ACROSS", ""], ["1", "A griddle's little sister"], ["4", "Fellow traveler, in Moscow"], ["5", "Like a sign at night"], ["DOWN", ""], ["1", "They cool on a sill"], ["2", "Where a road sleeps"], ["3", "It's up there"]]:
		var is_head: bool = (clue[1] as String).is_empty()
		DinerYard.write(on, clue[0], Vector2(34, y), 20, ink, "serif_bold")
		DinerYard.write(on, clue[1], Vector2(66, y), 20, ink, "serif")
		y += 26.0 if not is_head else 25.0
	DinerYard.write(on, "Huh." if is_solved else "seven letters???", Vector2(370, 640), 44, Color("35406a"))
	DinerYard.write(on, "- Dot", Vector2(430, 690), 36, Color("35406a"))
