class_name LibDeskBookCard
extends Control
## The card from a book's pocket: who had it, and when it was due.

const DOTS := Vector2i(560, 900)
const SIZE := Vector2(0.1, 0.161)

var entry: Dictionary = {}
var fresh := "" ## The date just stamped.
var reader := ""


func _draw() -> void:
	LibDeskPaper.ground(self, Color("dccb9c"), hash(entry.get("id", "")) % 9999)
	var red := Color(LibDeskPaper.RED, 0.6)
	LibDeskPaper.typed(self, String(entry.get("mark", "")), Vector2(30, 56), 34)
	var y := 100.0
	for line: String in LibDeskPaper.wrapped(String(entry.get("title", "")), 26).slice(0, 2):
		LibDeskPaper.typed(self, line, Vector2(30, y), 32)
		y += 38
	draw_line(Vector2(0, 188), Vector2(size.x, 188), red, 3.0)
	draw_line(Vector2(232, 188), Vector2(232, size.y), red, 2.0)
	draw_string(Lettering.font("serif"), Vector2(30, 220), "DUE", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, red)
	draw_string(Lettering.font("serif"), Vector2(256, 220), "READER", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, red)
	var rows := LibDeskWords.card_rows(entry)
	for i: int in 13:
		y = 276.0 + i * 50
		draw_line(Vector2(0, y + 8), Vector2(size.x, y + 8), Color(LibDeskPaper.INK, 0.25), 1.5)
	for i: int in rows.size():
		_row(276.0 + i * 50, rows[i][0], rows[i][1], i)
	if not fresh.is_empty():
		_row(276.0 + rows.size() * 50, fresh, reader if not reader.is_empty() else "whoever is awake", 77)


func _row(y: float, date: String, who: String, seed_number: int) -> void:
	var luck := absi(hash([seed_number, entry.get("id", "")]))
	draw_set_transform(Vector2(24, y), (luck % 9 - 4) * 0.008)
	draw_string(Lettering.font("bold"), Vector2.ZERO, date, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color(LibDeskPaper.INKS[luck / 9 % 5], 0.8))
	draw_set_transform(Vector2.ZERO)
	LibDeskPaper.ink(self, who, Vector2(250, y), 40, Color("2c3448").lerp(Color("5a4634"), luck % 10 / 10.0))
