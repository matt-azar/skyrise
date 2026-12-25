class_name LullDeskLeaf
extends Control
## A loose sheet in the arranger's room: the cover of a score, or one of the Tuesdays.

const PIXELS := Vector2(900, 620)
const INK := Color("33313a")
const KEY := 10 # Its signature is that of E flat, as "The Lull" has.
const SIGNATURE_FLATS := "BEA"
const LETTERS := "CDEFGAB"

var heading := ""
var by := ""
var note := ""
var bar := "" # Notes such as "G4:3 Bb4 D5:4", each with its length in eighths.
var lit := -1 # The note being heard.
var paper := Color("efe6cf")


func _init() -> void:
	size = PIXELS


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, PIXELS), paper)
	draw_rect(Rect2(Vector2.ZERO, PIXELS).grow(-22.0), Color("8d7f6c"), false, 2.0)
	if bar.is_empty():
		_write(heading, "deco", 64, 170.0, Color("23325a"))
		draw_line(Vector2(330, 208), Vector2(570, 208), Color("c77a55"), 5.0, true)
		_write(by, "serif", 34, 262.0, INK)
		_write(note, "hand", 52, 370.0, Color("a8321f"))
		return
	_write(heading, "hand", 76, 104.0, INK)
	const GAP := 25.0
	const TOP := 210.0
	LullDeskMusic.draw_staff(self, 70.0, 830.0, TOP, GAP, KEY, Color("8d7f6c"), 1, 250.0)
	var notes := read(bar)
	for i: int in notes.size():
		var x := 285.0 + float(notes[i].at) * 66.0
		var ink := Color("a8321f") if i == lit else INK
		LullDeskMusic.draw_note(self, x, notes[i].place, notes[i].length, TOP, GAP, ink)
		var y := LullDeskMusic.height_of(notes[i].place, TOP, GAP)
		match int(notes[i].mark):
			-1:
				LullDeskMusic.draw_flat(self, Vector2(x - 34.0, y), GAP, ink)
			1:
				LullDeskMusic.draw_natural(self, Vector2(x - 34.0, y), GAP, ink)
	_write(note, "hand", 52, 452.0, Color("26346e"))


func _write(text: String, font: String, points: int, base: float, ink: Color) -> void:
	draw_multiline_string(Lettering.font(font), Vector2(60, base), text, HORIZONTAL_ALIGNMENT_CENTER, PIXELS.x - 120.0, points, 4, ink)


## The notes of a bar: where on the staff, which mark it needs, when, and which key it is.
static func read(from: String) -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	var at := 0
	for word: String in from.split(" ", false):
		var halves := word.split(":")
		var length := halves[1].to_int() if halves.size() > 1 else 1
		if halves[0] != "r":
			var letter := halves[0][0]
			var flat := halves[0][1] == "b"
			var octave := halves[0].right(1).to_int()
			var plain := [0, 2, 4, 5, 7, 9, 11][LETTERS.find(letter)] as int + (octave + 1) * 12
			var usual := SIGNATURE_FLATS.contains(letter)
			made.append({"note": plain - (1 if flat else 0), "place": LETTERS.find(letter) + (octave - 4) * 7 - 1, "mark": 0 if flat == usual else (-1 if flat else 1), "at": at, "length": length})
		at += length
	return made
