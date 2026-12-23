class_name Office80TypedSheet
extends RefCounted
## What a typewriter has put on a sheet: every strike, in order, with no erasing.
## `sheet()` turns it into a page others can read, copy and shred.

enum Ink { BLACK, RED, WHITE }

const COLUMNS := 48
const LINES := 25
const BELL_AT := COLUMNS - 7
const POINTS := 22
const LEFT := 64.0
const ADVANCE := 13.2

## Each strike is [line, column, letter, ink].
var strikes: Array = []
var line := 0
var column := 0
var red := false


## Letters the ball carries.
static func has_letter(letter: String) -> bool:
	return letter.length() == 1 and ((letter.unicode_at(0) > 32 and letter.unicode_at(0) < 127) or letter in "½¼¢°éñüö")


## The height of a line in a page's dots, the same as DocumentPage gives it.
static func pitch() -> float:
	return ceilf(Lettering.font("typed").get_height(POINTS)) + 14.0


static func from_text(text: String) -> Office80TypedSheet:
	var made := Office80TypedSheet.new()
	made.write(text)
	return made


## Copies and stamped pages don't go back into a typewriter.
static func can_feed(sheet: Dictionary) -> bool:
	return sheet.has("strikes") and not sheet.has("copy") and not sheet.has("stamped")


## The typed page a sheet was made from, or null if it came from elsewhere.
static func from_sheet(sheet: Dictionary) -> Office80TypedSheet:
	if not sheet.has("strikes"):
		return null
	var made := Office80TypedSheet.new()
	made.restore(sheet)
	return made


func write(text: String) -> void:
	for letter: String in text:
		if letter == "\n":
			new_line()
		elif letter == " ":
			space()
		else:
			strike(letter)


## False if the carrier is against the margin.
func strike(letter: String) -> bool:
	if column >= COLUMNS:
		return false
	strikes.append([line, column, letter, Ink.RED if red else Ink.BLACK])
	column += 1
	return true


func space() -> bool:
	if column >= COLUMNS:
		return false
	column += 1
	return true


func back() -> bool:
	if column == 0:
		return false
	column -= 1
	return true


## Steps back and covers the last letter there. False if there was nothing.
func white_out() -> bool:
	if not back():
		return false
	var under := letter_at(line, column)
	if under == " ":
		return false
	strikes.append([line, column, under, Ink.WHITE])
	return true


func new_line() -> bool:
	column = 0
	return roll(1)


func roll(by: int) -> bool:
	var before := line
	line = clampi(line + by, 0, LINES - 1)
	return line != before


func letter_at(on_line: int, at: int) -> String:
	for i: int in range(strikes.size() - 1, -1, -1):
		var one: Array = strikes[i]
		if int(one[0]) == on_line and int(one[1]) == at:
			return " " if int(one[3]) == Ink.WHITE else String(one[2])
	return " "


func last_line() -> int:
	var last := -1
	for one: Array in strikes:
		last = maxi(last, int(one[0]))
	return last


func is_blank() -> bool:
	return strikes.is_empty()


## Plain words, one string for each line down to the last.
func lines() -> PackedStringArray:
	return _read()[0]


func sheet() -> Dictionary:
	var read := _read()
	var blocks: Array = []
	for i: int in (read[0] as PackedStringArray).size():
		# A space in this typeface is half as wide as its letters.
		var words := (read[0][i] as String).replace(" ", "  ")
		blocks.append({"title" if read[1][i] else "text": words if not words.is_empty() else " ", "points": POINTS})
	return {
		"name": "typed page" if not strikes.is_empty() else "blank page", "style": "typed", "size": [0.21, 0.28], "accent": "a02a22",
		"pages": [blocks], "strikes": strikes.duplicate(true), "line": line, "column": column,
	}


func capture() -> Dictionary:
	return {"strikes": strikes.duplicate(true), "line": line, "column": column, "red": red}


func restore(state: Dictionary) -> void:
	strikes = (state.get("strikes", []) as Array).duplicate(true)
	line = clampi(int(state.get("line", 0)), 0, LINES - 1)
	column = clampi(int(state.get("column", 0)), 0, COLUMNS)
	red = bool(state.get("red", false))


## The words of each line, and whether most of its letters are red.
func _read() -> Array:
	var grid: Array[PackedStringArray] = []
	var reds: PackedInt32Array = []
	for i: int in last_line() + 1:
		var row := PackedStringArray()
		row.resize(COLUMNS)
		row.fill(" ")
		grid.append(row)
		reds.append(0)
	for one: Array in strikes:
		var on := int(one[0])
		grid[on][int(one[1])] = " " if int(one[3]) == Ink.WHITE else String(one[2])
		reds[on] += 1 if int(one[3]) == Ink.RED else (-1 if int(one[3]) == Ink.BLACK else 0)
	var words := PackedStringArray()
	var red_lines: Array[bool] = []
	for i: int in grid.size():
		words.append("".join(grid[i]).rstrip(" "))
		red_lines.append(reds[i] > 0)
	return [words, red_lines]
