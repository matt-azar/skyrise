class_name LibDeskLedgerPage
extends Control
## One page of the loans register: ruled columns, and rows in the hand of whoever was on the
## desk that night.

const DOTS := Vector2i(1000, 1320)
const LINE := 88.0
const FIRST := 246.0
const COLUMNS: Array[float] = [40.0, 176.0, 556.0, 806.0] # Date, book, reader, back
const HANDS: Dictionary[String, Array] = {
	"pym": ["hand", 37, Color("2c3f68")], "sorrel": ["hand", 31, Color("4a4038")], "wren": ["script", 27, Color("1d1a18")],
	"adeyemi": ["script", 26, Color("6a2c4a")], "halloran": ["hand", 39, Color("2a4a3a")],
}

var page: Dictionary = {} ## {"head", "hand", "rows": [[date, book, reader, back, remark], ...], "foot"}
var chosen := -1 ## The row being pointed at.
var is_left := false


func _draw() -> void:
	LibDeskPaper.ground(self, Color("e3d8b8"), hash(page.get("head", "")) % 9999)
	# The gutter's shade.
	for i: int in 12:
		var x := size.x - 6.0 * i - 6.0 if is_left else 6.0 * i
		draw_rect(Rect2(x, 0, 6, size.y), Color(0.25, 0.17, 0.08, 0.22 - i * 0.018))
	var red := Color(LibDeskPaper.RED, 0.55)
	draw_string(Lettering.font("serif_bold"), Vector2(0, 84), String(page.get("head", "")), HORIZONTAL_ALIGNMENT_CENTER, size.x, 46, Color("3a2f24"))
	draw_line(Vector2(30, 112), Vector2(size.x - 30, 112), red, 3.0)
	if page.has("text"):
		var y := 180.0
		for line: String in page.text:
			y = LibDeskPaper.written(self, line, Vector2(70, y), size.x - 150, 45, HANDS[String(page.get("hand", "pym"))][2]) + 22.0
		return
	var heads: Array[String] = ["Date", "Book", "Reader", "Returned"]
	for i: int in 4:
		draw_string(Lettering.font("serif_italic"), Vector2(COLUMNS[i], 152), heads[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, red)
		if i > 0:
			draw_line(Vector2(COLUMNS[i] - 14, 112), Vector2(COLUMNS[i] - 14, size.y - 30), Color(red, 0.4), 1.5)
	var y := FIRST
	while y < size.y - 40:
		draw_line(Vector2(30, y + 24), Vector2(size.x - 30, y + 24), Color("3f5f8a", 0.28), 1.5)
		y += LINE
	var rows: Array = page.get("rows", [])
	for i: int in rows.size():
		_row(rows[i], FIRST + i * LINE, i)
	if page.has("foot"):
		LibDeskPaper.written(self, String(page.foot), Vector2(60, FIRST + rows.size() * LINE + 30), size.x - 130, 36, LibDeskPaper.INK, -0.008)


func _row(row: Array, y: float, i: int) -> void:
	if i == chosen:
		draw_rect(Rect2(28, y - 48, size.x - 56, LINE - 6), Color(0.85, 0.65, 0.25, 0.32))
	var hand: Array = HANDS[String(row[5]) if row.size() > 5 and HANDS.has(row[5]) else String(page.get("hand", "pym"))]
	var ends: Array[float] = [COLUMNS[1], COLUMNS[2], COLUMNS[3], size.x - 20]
	for k: int in 4:
		var text := String(row[k])
		if text.is_empty():
			continue
		var font := Lettering.font(hand[0])
		var points: int = hand[1]
		while points > 16 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > ends[k] - COLUMNS[k] - 18:
			points -= 1
		LibDeskPaper.ink(self, text, Vector2(COLUMNS[k], y), points, hand[2], ((i * 7 + k * 3) % 5 - 2) * 0.003, hand[0])
	if row.size() > 4 and not String(row[4]).is_empty():
		var points := 27
		while points > 15 and Lettering.font("hand").get_string_size(row[4], HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > size.x - COLUMNS[1] - 40:
			points -= 1
		LibDeskPaper.ink(self, row[4], Vector2(COLUMNS[1] + 10, y + 30), points, Color(LibDeskPaper.RED, 0.9))
	if row.size() > 6 and bool(row[6]):
		LibDeskPaper.stamped(self, PackedStringArray(["RETURNED"]), Vector2(845, y - 4), Vector2(250, 66), LibDeskPaper.INKS[0], 0, -0.06, 31)
