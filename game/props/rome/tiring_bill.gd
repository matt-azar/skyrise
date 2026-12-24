class_name RomeTiringBill
extends Control
## A playbill, as the hand press prints it.

const SIZE := Vector2i(520, 760)
const INK := Color("221a16")
const RED := Color("96231c")
const LINES: Array[Array] = [
	["THE TRAGEDY OF JULIUS CAESAR", "THE MERRY COBBLER OF ROME", "CAESAR AND THE CLOCK", "THE GHOST AT PHILIPPI", "THREE AND THIRTY WOUNDS", "PORTIA AND THE SECRET"],
	["most lamentable", "exceeding long", "newly corrected", "very nearly true", "acted before nobody", "with fewer deaths"],
	["with a LION, that goes surly by", "with REAL THUNDER, by hand", "with a GHOST, who is punctual", "with DAGGERS that hurt nobody", "with a CLOCK that strikes", "with BEET JUICE in quantity"],
	["This afternoon, if dry", "At three of the clock", "On the Ides, as usual", "Until the candles give out", "Whether you come or not", "Tomorrow, creeping"],
]
const PARTS: Array[String] = ["Title", "What kind", "With what", "When"]

var chosen: Array[int] = [0, 0, 0, 0]
var lit := -1 ## The line being set, which is drawn in red while it is on the press.
var pressed_in := 1.0 ## How well it took the ink.


func _init() -> void:
	size = SIZE


func show_bill(with: Array, line := -1) -> void:
	for i: int in 4:
		chosen[i] = int(with[i])
	lit = line
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("eadfc0"))
	var dice := RandomNumberGenerator.new()
	dice.seed = chosen[0] * 7 + chosen[1] * 31 + chosen[2] * 101 + 3
	for i: int in 30:
		draw_circle(Vector2(dice.randf() * SIZE.x, dice.randf() * SIZE.y), dice.randf_range(0.6, 2.4), Color(0.4, 0.28, 0.12, 0.25))
	draw_rect(Rect2(18, 18, SIZE.x - 36, SIZE.y - 36), INK, false, 4)
	draw_rect(Rect2(27, 27, SIZE.x - 54, SIZE.y - 54), INK, false, 1.5)
	var serif := Lettering.font("serif")
	var bold := Lettering.font("serif_bold")
	_line(serif, "The company, by candlelight, presents", 74, 22, INK)
	_line(serif, "the " + String(LINES[1][chosen[1]]), 124, 34, RED if lit == 1 else INK)
	var y := 196.0
	for row: String in _rows(LINES[0][chosen[0]]):
		var points := 74
		while bold.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > SIZE.x - 90 and points > 20:
			points -= 2
		_line(bold, row, y + points * 0.35, points, RED if lit in [-1, 0] else INK)
		y += points * 0.95 + 8.0
	_laurel(Vector2(SIZE.x / 2.0, 512))
	_line(serif, LINES[2][chosen[2]], 600, 27, RED if lit == 2 else INK)
	draw_line(Vector2(120, 622), Vector2(SIZE.x - 120, 622), INK, 1.5)
	_line(bold, LINES[3][chosen[3]], 660, 28, RED if lit == 3 else INK)
	_line(serif, "All Rome played by Mistress IVY", 702, 20, INK)


func _rows(title: String) -> PackedStringArray:
	var out := PackedStringArray()
	var small := ["THE", "OF", "AT", "AND"]
	var line := ""
	for word: String in title.split(" "):
		line = word if line.is_empty() else line + " " + word
		if word not in small and out.size() < 3:
			out.append(line)
			line = ""
	if not line.is_empty():
		out.append(line)
	return out


func _line(font: Font, text: String, y: float, points: int, color: Color) -> void:
	draw_string(font, Vector2(34, y), text, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x - 68, points, color)


## A woodcut wreath with a dagger through it.
func _laurel(at: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		for i: int in 9:
			var angle := PI / 2.0 + side * (0.25 + i * 0.27)
			var spot := at + Vector2(cos(angle), sin(angle)) * 44.0
			var way := Vector2(-sin(angle), cos(angle)) * side
			var out := Vector2(cos(angle), sin(angle))
			for turn: float in [-1.0, 1.0]:
				var tip := spot + way * 17.0 + out * 9.0 * turn
				var mid := (spot + tip) / 2.0
				var over := (tip - spot).orthogonal().normalized() * 4.5
				draw_colored_polygon(PackedVector2Array([spot, mid + over, tip, mid - over]), INK)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-5, -20), at + Vector2(5, -20), at + Vector2(4, 24), at + Vector2(0, 36), at + Vector2(-4, 24)]), INK)
	draw_rect(Rect2(at.x - 17, at.y - 26, 34, 6), INK)
	draw_rect(Rect2(at.x - 4, at.y - 46, 8, 20), INK)
