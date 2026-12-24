class_name Office80TypedPage
extends Control
## Draws a typewriter's strikes one by one, so that letters struck over each other
## both show, the ink is uneven, and white-out sits on top.

const PAPER := Color("ece6d4")
const INKS: Array[Color] = [Color("211f1c"), Color("9c2a20"), Color("f4f1e6")]

var typed: Office80TypedSheet

var _font: Font
var _paper := PAPER
var _inks := INKS


## A copied sheet brings its own paper and ink.
func _init(new_typed: Office80TypedSheet, sheet: Dictionary = {}) -> void:
	typed = new_typed
	if sheet.has("paper"):
		_paper = Color(String(sheet.paper))
		_inks = [Color(String(sheet.ink)), Color(String(sheet.ink)), _paper]
	size = DocumentPage.pixels({})
	_font = Lettering.font("typed")


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _paper)
	var pitch := Office80TypedSheet.pitch()
	var rise := _font.get_ascent(Office80TypedSheet.POINTS)
	for i: int in typed.strikes.size():
		var one: Array = typed.strikes[i]
		var letter: String = one[2]
		var wide := _font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, Office80TypedSheet.POINTS).x
		var at := Vector2(Office80TypedSheet.LEFT + int(one[1]) * Office80TypedSheet.ADVANCE + (Office80TypedSheet.ADVANCE - wide) / 2.0,
				DocumentPage.MARGIN + int(one[0]) * pitch + rise)
		# The same unevenness every time, from the strike's place in the order.
		var luck := hash(i * 7919 + letter.unicode_at(0))
		at += Vector2((luck % 7 - 3) * 0.12, (luck / 7 % 7 - 3) * 0.16)
		var ink := _inks[int(one[3])]
		if int(one[3]) == Office80TypedSheet.Ink.WHITE:
			# The patch is letter-shaped and never quite lines up.
			for shift: Vector2 in [Vector2.ZERO, Vector2(1.1, 0.3), Vector2(-1.1, 0), Vector2(0, 1.1), Vector2(0.2, -1.1), Vector2(0.8, 0.8), Vector2(-0.8, -0.8)]:
				draw_string(_font, at + shift, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, Office80TypedSheet.POINTS, Color(ink, 0.9))
			continue
		ink.a = 0.72 + (luck / 49 % 28) / 100.0
		draw_string(_font, at, letter, HORIZONTAL_ALIGNMENT_LEFT, -1, Office80TypedSheet.POINTS, ink)
		if luck % 3 == 0: # A heavier strike.
			draw_string(_font, at + Vector2(0.5, 0.2), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, Office80TypedSheet.POINTS, Color(ink, 0.4))
