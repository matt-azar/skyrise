class_name WaitingSheet
extends Control
## Draws the Bureau's paper: forms, the photograph card, the sheet for stamps and
## the receipt.

const SIZE := Vector2(900, 1273)
const EDGE := 78.0
const STAMPS: Array[Dictionary] = [
	{"text": "APPROVED"}, {"text": "DENIED"}, {"text": "PENDING"}, {"text": "SORRY"}, {"text": ""},
]
const INKS: Array[Color] = [Color("a8362b"), Color("2b4a86"), Color("3c6b3c")]
const PER_PAGE := 4

var kind := "blank"
var memory: Dictionary = {}
var form := "1"
var first := 0
var current := -1
var typing := ""
var picture: Texture2D


static func of(new_kind: String, new_memory: Dictionary) -> WaitingSheet:
	var sheet := WaitingSheet.new()
	sheet.kind = new_kind
	sheet.memory = new_memory
	sheet.size = SIZE
	return sheet


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("ebe3cd"))
	call("_draw_" + kind)


func _words(text: String, font: String, points: int, at: Vector2, wide: float, ink: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> float:
	var face := Lettering.font(font)
	draw_multiline_string(face, at + Vector2(0, face.get_ascent(points)), text, align, wide, points, -1, ink)
	return face.get_multiline_string_size(text, align, wide, points).y


func _head(title: String, number: String) -> void:
	draw_arc(Vector2(EDGE + 38, 108), 37, 0, TAU, 40, WaitingKit.INK, 3.0, true)
	draw_arc(Vector2(EDGE + 38, 108), 29, 0, TAU, 40, WaitingKit.INK, 1.5, true)
	draw_rect(Rect2(EDGE + 26, 88, 24, 5), WaitingKit.INK) # A chair, seen from the side.
	draw_line(Vector2(EDGE + 27, 90), Vector2(EDGE + 27, 128), WaitingKit.INK, 4.0)
	draw_line(Vector2(EDGE + 27, 110), Vector2(EDGE + 49, 110), WaitingKit.INK, 4.0)
	draw_line(Vector2(EDGE + 48, 110), Vector2(EDGE + 48, 128), WaitingKit.INK, 4.0)
	_words("BUREAU OF PENDING MATTERS", "sign", 25, Vector2(EDGE + 96, 72), 560, WaitingKit.INK)
	_words(title, "serif_bold", 46, Vector2(EDGE + 94, 100), 640, WaitingKit.INK)
	_words(number, "sign", 25, Vector2(SIZE.x - EDGE - 200, 72), 200, WaitingKit.INK, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_rect(Rect2(EDGE, 178, SIZE.x - EDGE * 2, 4), WaitingKit.INK)


func _draw_form() -> void:
	var facts: Dictionary = WaitingKit.data().forms[form]
	var questions: Array = facts.questions
	var answers: Dictionary = (memory.get("answers", {}) as Dictionary).get(form, {})
	_head(facts.title, "Form " + form)
	var y := 214.0
	for i: int in range(first, mini(first + PER_PAGE, questions.size())):
		var question: Dictionary = questions[i]
		if i == current:
			draw_rect(Rect2(EDGE - 26, y + 6, 8, 34), Color("b2582a"))
		y += _words("%d.  %s" % [i + 1, question.ask], "serif_bold", 31, Vector2(EDGE, y), SIZE.x - EDGE * 2, WaitingKit.INK) + 8
		var answer: String = answers.get(str(i), "")
		if question.has("type"):
			var text := typing + "_" if i == current else answer
			if answer == "-" and i != current:
				text = ""
				_words("left blank, on purpose", "hand", 34, Vector2(EDGE + 44, y - 2), 700, Color(WaitingKit.PEN, 0.6))
			var points := 46
			while points > 24 and Lettering.font("hand").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > SIZE.x - EDGE * 2 - 50:
				points -= 2
			_words(text, "hand", points, Vector2(EDGE + 40, y - 6), SIZE.x - EDGE * 2, WaitingKit.PEN)
			draw_line(Vector2(EDGE + 30, y + 50), Vector2(SIZE.x - EDGE, y + 50), Color(WaitingKit.INK, 0.55), 2.0)
			y += 78
		else:
			var options: Array = question.pick
			for k: int in options.size():
				var box := Rect2(EDGE + 32, y + 5, 25, 25)
				draw_rect(box, WaitingKit.INK, false, 2.0)
				if i == current:
					_words(str(k + 1), "sign", 20, box.position + Vector2(-26, 0), 24, Color("b2582a"))
				_words(options[k], "serif", 30, Vector2(EDGE + 74, y - 3), 660, WaitingKit.INK)
				if answer == options[k]:
					draw_polyline(PackedVector2Array([box.position + Vector2(-2, 12), box.position + Vector2(10, 27), box.position + Vector2(36, -12)]), WaitingKit.PEN, 5.0, true)
				y += 41
			if answer == "-":
				_words("left blank, on purpose", "hand", 34, Vector2(EDGE + 480, y - 60), 340, Color(WaitingKit.PEN, 0.6))
			y += 22
	if form == "2" and first > 0 or form == "1":
		_words(facts.foot, "serif", 22, Vector2(EDGE, 1196), SIZE.x - EDGE * 2, Color(WaitingKit.INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER)


func _draw_card() -> void:
	_head("Likeness", "Form 6")
	var frame := Rect2(EDGE + 92, 250, 560, 560)
	draw_rect(frame.grow(12), Color("d5cbb2"))
	if picture != null:
		draw_texture_rect(picture, frame, false)
	else:
		draw_rect(frame, Color("93aeb0"))
	var y := 860.0
	for line: Array in [["Name", String(memory.get("name", "The applicant"))], ["Height", String(memory.get("height", "As shown"))], ["Number", "%d" % int(memory.get("number", 0))], ["Features", "Waiting"]]:
		_words(line[0], "serif", 30, Vector2(EDGE + 92, y), 200, Color(WaitingKit.INK, 0.75))
		_words(line[1], "hand", 46, Vector2(EDGE + 270, y - 12), 480, WaitingKit.PEN)
		y += 62
	_words("Do not smile. Do not not smile.", "serif", 22, Vector2(EDGE, 1196), SIZE.x - EDGE * 2, Color(WaitingKit.INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER)


func _draw_stamps() -> void:
	_head("Outcomes and Witness", "Form 12")
	_words("Stamps. All three.", "serif_bold", 31, Vector2(EDGE, 210), 700, WaitingKit.INK)
	draw_rect(Rect2(EDGE, 262, SIZE.x - EDGE * 2, 540), Color(WaitingKit.INK, 0.6), false, 2.0)
	for mark: Array in memory.get("stamps", []):
		print_mark(self, int(mark[0]), INKS[int(mark[1])], Vector2(float(mark[2]) * SIZE.x, 262 + float(mark[3]) * 540), float(mark[4]))
	_words("Witness. Living.", "serif_bold", 31, Vector2(EDGE, 834), 700, WaitingKit.INK)
	draw_rect(Rect2(EDGE, 886, SIZE.x - EDGE * 2, 270), Color(WaitingKit.INK, 0.6), false, 2.0)
	if memory.get("witness", false):
		leaf(self, Vector2(SIZE.x * 0.56, 1024), 0.32, Color("3c5a3c"))
	_words("The witness need not sign. The witness need not know.", "serif", 22, Vector2(EDGE, 1196), SIZE.x - EDGE * 2, Color(WaitingKit.INK, 0.7), HORIZONTAL_ALIGNMENT_CENTER)


func _draw_receipt() -> void:
	var held: bool = memory.get("step", "") == "held"
	_head("Receipt", "Form 0")
	var matter := String(memory.get("matter", ""))
	if matter in ["", "-"]:
		matter = "(Not stated. We didn't ask twice.)"
	var y := 250.0
	y += _words("HELD" if held else "RETURNED TO OWNER, STAMPED", "bold", 58, Vector2(EDGE, y), SIZE.x - EDGE * 2, Color("a8481f")) + 30
	y += _words(matter, "hand", 62, Vector2(EDGE + 20, y), SIZE.x - EDGE * 2 - 40, WaitingKit.PEN) + 40
	for line: Array in [["For", String(memory.get("name", "The applicant"))], ["Drawer", "%d" % int(memory.get("number", 0)) if held else "None"], ["Until", "Asked for" if held else "You like"], ["Fee", "Nothing. Paid."]]:
		_words(line[0], "serif", 34, Vector2(EDGE, y), 200, Color(WaitingKit.INK, 0.75))
		_words(line[1], "typed", 36, Vector2(EDGE + 190, y), 560, WaitingKit.INK)
		y += 62
	y += 34
	_words("You don't need to keep this. We keep the other half." if held else "You did all the right things in the right order. Nobody can take that off you.", "serif", 34, Vector2(EDGE, y), SIZE.x - EDGE * 2, WaitingKit.INK)
	print_mark(self, 2 if held else 0, INKS[1 if held else 2], Vector2(620, 1090), -0.16)


## One rubber stamp's mark. The last one is a bird.
static func print_mark(on: CanvasItem, which: int, ink: Color, at: Vector2, turn: float) -> void:
	on.draw_set_transform(at, turn, Vector2.ONE)
	var worn := Color(ink, 0.82)
	if which == 4:
		var body := PackedVector2Array([Vector2(-58, 12), Vector2(-30, -8), Vector2(-6, -16), Vector2(12, -34), Vector2(34, -34), Vector2(42, -26), Vector2(58, -22), Vector2(42, -15), Vector2(34, 8), Vector2(10, 24), Vector2(-16, 22), Vector2(-34, 16)])
		on.draw_colored_polygon(body, worn)
		on.draw_circle(Vector2(28, -24), 3.5, Color("ebe3cd"))
		on.draw_line(Vector2(0, 22), Vector2(-4, 46), worn, 3.5)
		on.draw_line(Vector2(12, 21), Vector2(12, 46), worn, 3.5)
	else:
		var text: String = STAMPS[which].text
		var face := Lettering.font("bold")
		var wide := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 58).x
		on.draw_rect(Rect2(-wide / 2 - 20, -42, wide + 40, 84), worn, false, 6.0)
		on.draw_rect(Rect2(-wide / 2 - 11, -33, wide + 22, 66), worn, false, 2.0)
		on.draw_string(face, Vector2(-wide / 2, 21), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 58, worn)
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A leaf pressed to the page: half of it took, and half of it didn't.
static func leaf(on: CanvasItem, at: Vector2, turn: float, ink: Color) -> void:
	on.draw_set_transform(at, turn, Vector2.ONE)
	var outline := PackedVector2Array()
	for i: int in 25:
		var t := i / 24.0
		outline.append(Vector2(-190 + 380 * t, -78 * pow(sin(PI * pow(t, 0.8)), 0.9)))
	for i: int in range(23, 0, -1):
		var t := i / 24.0
		outline.append(Vector2(-190 + 380 * t, 70 * pow(sin(PI * pow(t, 0.8)), 0.9)))
	on.draw_colored_polygon(outline, Color(ink, 0.5))
	on.draw_line(Vector2(-240, 6), Vector2(185, 0), Color(ink, 0.95), 5.0, true)
	for i: int in 9:
		var x := -150.0 + i * 35.0
		var long := 58.0 * sin(PI * (x + 190.0) / 380.0)
		on.draw_line(Vector2(x, 0), Vector2(x + 34, -long), Color("ebe3cd"), 3.0, true)
		on.draw_line(Vector2(x, 0), Vector2(x + 34, long * 0.9), Color("ebe3cd"), 3.0, true)
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
