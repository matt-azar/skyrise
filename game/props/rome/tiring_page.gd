class_name RomeTiringPage
extends Control
## One page of the prompt-book: the printed play, and the prompter's hand in the margin.
## `layout()` cuts the whole play into pages once.

const SIZE := Vector2i(800, 1104)
const NOTES := "res://data/julius_caesar/tiring_book.json"
const BODY := 546.0 ## How wide the print is.
const TOP := 104.0
const BOTTOM := 1040.0
const LINE := 29.0
const POINTS := 23
const INK := Color("2a201a")
const RED := Color("8e2a22")
const HAND := Color("27406e")
const ACTS: Array[String] = ["I", "II", "III", "IV", "V"]

static var _pages: Array = [] # Of {scene, lines}. A line is {y, kind, text, note, cut, say}.
static var _starts: Dictionary[String, int] = {}

var number := 0
## A verse the prompter has just whispered: its line gets a pointing mark.
var marked := -1


static func layout() -> Array:
	if not _pages.is_empty():
		return _pages
	var notes: Array = Building.read_json(NOTES).notes
	var used: Dictionary = {}
	var serif := Lettering.font("serif")
	_pages.append({"scene": "", "lines": []}) # The title page.
	for scene: Dictionary in Building.read_json(Rome.PLAY).scenes:
		var id := String(scene.id)
		var lines: Array = []
		var y := TOP + 128.0
		_starts[id] = _pages.size()
		lines.append({"y": TOP, "kind": "act", "text": "ACT %s. SCENE %s." % [ACTS[id[0].to_int() - 1], ["I", "II", "III", "IV", "V"][id[2].to_int() - 1]]})
		lines.append({"y": TOP + 62.0, "kind": "place", "text": scene.place})
		var last := ""
		for speech: Array in scene.speeches:
			var who := String(speech[0])
			var rows: Array = []
			if not who.is_empty() and who != last:
				rows.append({"kind": "who", "text": who.capitalize() if who != "VARRO. CLAUDIUS" else "Varro. Claudius"})
			last = who
			for verse: String in String(speech[1]).split("\n"):
				var first := true
				for piece: String in _wrapped(verse, serif, 20 if who.is_empty() else POINTS):
					var row := {"kind": "stage" if who.is_empty() else "verse", "text": piece, "say": verse if first else "", "more": not first}
					if first:
						for i: int in notes.size():
							if not used.has(i) and notes[i].scene == id and verse.containsn(String(notes[i].at)):
								used[i] = true
								row["note"] = notes[i].note
								row["cut"] = int(notes[i].get("cut", 0))
								break
					rows.append(row)
					first = false
			if y + (LINE * 2.4 if not who.is_empty() else LINE) > BOTTOM: # Never a name alone at the foot.
				_pages.append({"scene": id, "lines": lines})
				lines = []
				y = TOP
			y += 7.0
			for row: Dictionary in rows:
				if y > BOTTOM:
					_pages.append({"scene": id, "lines": lines})
					lines = []
					y = TOP
				row["y"] = y
				lines.append(row)
				y += LINE if row.kind != "who" else 25.0
		_pages.append({"scene": id, "lines": lines})
	if _pages.size() % 2 == 1:
		_pages.append({"scene": "", "lines": []})
	return _pages


static func start_of(scene: String) -> int:
	layout()
	return _starts[scene]


## Whether every note has found its verse, for tests.
static func notes_placed() -> int:
	var count := 0
	for page: Dictionary in layout():
		for row: Dictionary in page.lines:
			count += int(row.has("note"))
	return count


static func _wrapped(verse: String, font: Font, points: int) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for word: String in verse.split(" "):
		var longer := word if line.is_empty() else line + " " + word
		if font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > BODY - (0.0 if out.is_empty() else 26.0) and not line.is_empty():
			out.append(line)
			line = word
		else:
			line = longer
	out.append(line)
	return out


func _init(page := 0) -> void:
	number = page
	size = SIZE


func show_page(page: int, mark := -1) -> void:
	number = page
	marked = mark
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("e9dcba"))
	var left := number % 2 == 0
	for i: int in 14: # The gutter, and a browned edge.
		var x := SIZE.x - 1.0 - i * 5.0 if left else i * 5.0
		draw_rect(Rect2(x - (4.0 if left else 0.0), 0, 5, SIZE.y), Color(0.3, 0.2, 0.1, 0.2 * (1.0 - i / 14.0)))
		draw_rect(Rect2(0.0 if left else SIZE.x - 3.0 - i * 3.0, 0, 3 + i * 3 if left else 3, SIZE.y), Color(0.45, 0.3, 0.12, 0.012 if left else 0.1 * (1.0 - i / 14.0)))
	var dice := RandomNumberGenerator.new()
	dice.seed = number * 77 + 5
	for i: int in 5:
		draw_circle(Vector2(dice.randf_range(0, SIZE.x), dice.randf_range(0, SIZE.y)), dice.randf_range(2, 16), Color(0.5, 0.33, 0.12, dice.randf_range(0.03, 0.1)))
	if number >= layout().size():
		return
	var page: Dictionary = layout()[number]
	if String(page.scene).is_empty():
		_front(number == 0)
		return
	var serif := Lettering.font("serif")
	var bold := Lettering.font("serif_bold")
	var hand := Lettering.font("hand")
	var x := 214.0 if left else 44.0
	var margin := 20.0 if left else 608.0
	_centered(serif, "Julius Caesar" if left else "Act %s, Scene %s" % [ACTS[String(page.scene)[0].to_int() - 1], ACTS[String(page.scene)[2].to_int() - 1]], x, 58, 20, INK)
	draw_line(Vector2(x, 72), Vector2(x + BODY, 72), INK, 1.5)
	draw_line(Vector2(margin + (180 if left else -10), 40), Vector2(margin + (180 if left else -10), 1060), Color(RED, 0.35), 1.0)
	draw_string(serif, Vector2(x if left else x + BODY - 40, 1078), str(number), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, INK)
	var free := 0.0 # Where the margin is empty again.
	for i: int in (page.lines as Array).size():
		var row: Dictionary = page.lines[i]
		var y := float(row.y) + 22.0
		match String(row.kind):
			"act":
				_centered(bold, row.text, x, y + 12, 36, INK)
			"place":
				_centered(serif, row.text, x, y, 21, INK)
				draw_line(Vector2(x + BODY * 0.38, y + 18), Vector2(x + BODY * 0.62, y + 18), RED, 2)
			"who":
				draw_string(bold, Vector2(x, y - 1), row.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, RED)
			"stage":
				draw_string(serif, Vector2(x + 40, y), row.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("5a4636"))
			"verse":
				draw_string(serif, Vector2(x + (26.0 if row.more else 0.0), y), row.text, HORIZONTAL_ALIGNMENT_LEFT, -1, POINTS, INK)
		if i == marked: # A little hand would be too much. A tick, freshly made.
			var at := Vector2(x - 17, y - 8) if left else Vector2(x + BODY + 6, y - 8)
			draw_polyline(PackedVector2Array([at + Vector2(-5, 0), at, at + Vector2(9, -14)]), RED, 3.0, true)
		if row.has("note"):
			var words := String(row.note)
			var tall := hand.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, 166, 27).y
			var from := clampf(maxf(float(row.y) - 4.0, free), 30.0, 1070.0 - tall)
			draw_multiline_string(hand, Vector2(margin, from + 24), words, HORIZONTAL_ALIGNMENT_LEFT, 166, 27, -1, HAND)
			free = from + tall + 10.0
			var end := Vector2(margin + 168, from + 14) if left else Vector2(margin - 4, from + 14)
			draw_line(end, Vector2(x - 6, y - 7) if left else Vector2(x + minf(BODY, serif.get_string_size(row.text, HORIZONTAL_ALIGNMENT_LEFT, -1, POINTS).x + 8.0), y - 7), Color(HAND, 0.55), 1.6, true)
			if int(row.get("cut", 0)) > 0:
				for k: int in int(row.cut):
					if i + k < (page.lines as Array).size():
						var at_y := float(page.lines[i + k].y) + 15.0
						draw_line(Vector2(x - 2, at_y + 3), Vector2(x + BODY * 0.86, at_y - 2), Color(HAND, 0.7), 2.0, true)


func _centered(font: Font, text: String, x: float, y: float, points: int, color: Color) -> void:
	draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_CENTER, BODY, points, color)


func _front(title: bool) -> void:
	var serif := Lettering.font("serif")
	var bold := Lettering.font("serif_bold")
	if not title:
		draw_string(Lettering.font("hand"), Vector2(160, 420), "Leave it as you found it,", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, HAND)
		draw_string(Lettering.font("hand"), Vector2(160, 480), "which was open.", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, HAND)
		return
	var x := 127.0
	_centered(serif, "THE TRAGEDY OF", x, 250, 34, INK)
	_centered(bold, "JULIUS", x, 350, 92, RED)
	_centered(bold, "CAESAR", x, 440, 92, RED)
	draw_line(Vector2(x + 120, 480), Vector2(x + BODY - 120, 480), INK, 2)
	_centered(serif, "by William Shakespeare", x, 530, 30, INK)
	_centered(serif, "THE BOOK", x, 640, 26, INK)
	_centered(serif, "Not to be taken from the desk.", x, 680, 24, INK)
	draw_string(Lettering.font("hand"), Vector2(170, 860), "Nor written in.", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, HAND)
	draw_string(Lettering.font("hand"), Vector2(230, 910), "Too late.", HORIZONTAL_ALIGNMENT_LEFT, -1, 40, HAND)
