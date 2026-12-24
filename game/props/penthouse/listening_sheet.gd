extends Document
## A page of printed music with penciled notes: "Dinner for Two".

const INK := Color("2a2622")
const PENCIL := Color("5a5a62")
const LEFT := 60.0
const RIGHT := 740.0
const GAP := 11.0
## Steps above middle C, and beats, for each bar of the upper part.
const BARS: Array[Array] = [[[5, 2], [7, 1]], [[10, 2], [9, 1]], [[8, 3]], [[6, 2], [7, 1]], [[9, 2], [8, 1]], [[7, 2], [5, 1]], [[4, 2], [6, 1]], [[7, 3]]]


func _draw_page() -> void:
	super()
	var art := Control.new()
	art.size = Vector2(800, 1120)
	art.draw.connect(_draw_staves.bind(art))
	_sheet.add_child(art)


func _draw_staves(art: Control) -> void:
	if page > 0:
		return
	var hand := Lettering.font("hand")
	for system: int in 2:
		var top := 330.0 + system * 330.0
		for part: int in 2:
			var y := top + part * 120.0
			for line: int in 5:
				art.draw_line(Vector2(LEFT, y + line * GAP), Vector2(RIGHT, y + line * GAP), INK, 1.5, true)
			for bar: int in 5:
				var x := lerpf(LEFT, RIGHT, bar / 4.0)
				art.draw_line(Vector2(x, y), Vector2(x, y + 4 * GAP), INK, 2.0)
			art.draw_string(Lettering.font("serif"), Vector2(LEFT - 50, y + 30), "I." if part == 0 else "II.", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, INK)
		art.draw_line(Vector2(LEFT, top), Vector2(LEFT, top + 120 + 4 * GAP), INK, 4.0)
		for bar: int in 4:
			var beat := 0.0
			for note: Array in BARS[system * 4 + bar]:
				var at := Vector2(LEFT + (bar + (0.18 + beat / 3.0 * 0.75)) * (RIGHT - LEFT) / 4.0, top + 4 * GAP - (int(note[0]) - 2) * GAP / 2.0)
				_note(art, at, int(note[1]), int(note[0]))
				beat += float(note[1])
			# The second player's part is all rests.
			var middle := Vector2(LEFT + (bar + 0.5) * (RIGHT - LEFT) / 4.0, top + 120 + GAP)
			art.draw_rect(Rect2(middle - Vector2(9, 0), Vector2(18, 6)), INK)
	for i: int in 5:
		var x: float = [0.18, 0.68, 1.18, 1.68, 2.18][i]
		art.draw_string(hand, Vector2(LEFT + x * 170.0 - 8, 306), ["A", "C", "F", "E", "D"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 40, PENCIL)
	art.draw_string(hand, Vector2(LEFT + 10, 560), "Ivy knows this part.", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, PENCIL)


func _note(art: Control, at: Vector2, beats: int, step: int) -> void:
	art.draw_set_transform(at, -0.35, Vector2(1.35, 1.0))
	if beats == 1:
		art.draw_circle(Vector2.ZERO, 5.6, INK)
	else:
		art.draw_arc(Vector2.ZERO, 5.0, 0, TAU, 20, INK, 2.2, true)
	art.draw_set_transform(Vector2.ZERO)
	var up := step < 6
	art.draw_line(at + Vector2(7 if up else -7, 0), at + Vector2(7 if up else -7, -40 if up else 40), INK, 2.0)
	if beats == 3:
		art.draw_circle(at + Vector2(15, -3), 2.4, INK)
