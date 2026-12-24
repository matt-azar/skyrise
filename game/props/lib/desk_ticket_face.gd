class_name LibDeskTicketFace
extends Control
## The face of a reader's ticket: the name, and a space for each stamp in Lanthorn.TICKET.

const DOTS := Vector2i(1000, 1500)
const SIZE := Vector2(0.128, 0.192)
const COLUMNS := 3
const TOP := 372.0
const CELL := Vector2(306, 154)
## Printed small in each space before it is stamped: where to look.
const WHERE: Dictionary[String, String] = {
	"ticket": "Desk", "catalog": "Card catalog", "reading": "Anywhere", "borrowed": "Desk", "ladder": "Any ladder", "night": "Seat 29",
	"slip": "Book lift", "shelving": "Stacks", "presses": "Stacks", "story": "Children’s room", "popup": "Children’s room", "printed": "Bindery",
	"bound": "Bindery", "listened": "Stair hall", "posters": "Stair hall", "map": "Map room", "stereo": "Map room", "gilded": "Rare books",
	"scraped": "Rare books", "passage": "Not on the plan", "overdue": "Not on the plan",
}

var reader := ""
var stamps: Array = []


func _draw() -> void:
	LibDeskPaper.ground(self, Color("e2d3ac"), 28)
	var blue := Color("22355c")
	draw_rect(Rect2(26, 26, size.x - 52, size.y - 52), blue, false, 5.0)
	draw_rect(Rect2(36, 36, size.x - 72, size.y - 72), blue, false, 1.5)
	var bold := Lettering.font("serif_bold")
	draw_string(bold, Vector2(0, 112), "THE LANTHORN LIBRARY", HORIZONTAL_ALIGNMENT_CENTER, size.x, 62, blue)
	draw_string(Lettering.font("serif_italic"), Vector2(0, 168), "Reader’s ticket. Good at any hour.", HORIZONTAL_ALIGNMENT_CENTER, size.x, 38, blue)
	draw_string(Lettering.font("serif"), Vector2(70, 268), "Name", HORIZONTAL_ALIGNMENT_LEFT, -1, 34, blue)
	draw_line(Vector2(168, 274), Vector2(size.x - 70, 274), blue, 2.0)
	if not reader.is_empty():
		LibDeskPaper.ink(self, reader, Vector2(190, 262), 74, Color("26304a"), -0.012)
	draw_string(Lettering.font("serif_italic"), Vector2(0, 326), "Not transferable, except to someone who needs it.", HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, Color(blue, 0.8))
	var ids := Lanthorn.TICKET.keys()
	for i: int in ids.size():
		var id: String = ids[i]
		var corner := Vector2(41 + i % COLUMNS * CELL.x, TOP + i / COLUMNS * CELL.y)
		draw_rect(Rect2(corner + Vector2(3, 3), CELL - Vector2(6, 6)), Color(blue, 0.45), false, 1.5)
		draw_string(Lettering.font("serif_italic"), corner + Vector2(0, CELL.y - 16), WHERE.get(id, ""), HORIZONTAL_ALIGNMENT_CENTER, CELL.x, 24, Color(blue, 0.75))
		if id in stamps:
			var luck := absi(hash(id))
			var middle := corner + CELL / 2.0 + Vector2(luck % 13 - 6, luck / 13 % 11 - 9)
			var words := LibDeskPaper.wrapped(Lanthorn.TICKET[id].to_upper(), 14)
			LibDeskPaper.stamped(self, words, middle, Vector2(276, 128), LibDeskPaper.INKS[i % 5], luck / 7 % 4, (luck % 17 - 8) * 0.012, luck)
