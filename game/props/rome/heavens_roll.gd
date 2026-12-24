class_name RomeHeavensRoll
extends Control
## The cue roll on the storm desk: one column for each rope, and the words beside them. The
## paper runs down, and a cue is due when it meets the red thread.

const SIZE := Vector2(1000, 640)
const THREAD := 500.0
const PACE := 62.0 # Dots a second.
const LEFT := 34.0
const LANE := 122.0
const WORDS := 668.0
const INK := Color("2a201a")
const FADED := Color("8d7a60")
const RED := Color("8a2418")
const NAMES: Array[String] = ["WIND", "RAIN", "SHOT", "SHEET", "FIRE"]

var program: Dictionary = {}
var lanes: Array[StringName] = []
var time := 0.0
var going := false
## What became of each cue: 0 not yet, 1 near it, 2 on the word, -1 missed.
var marks := PackedInt32Array()
var chosen := 0
## Written on the paper when nothing is running.
var notes: Array[String] = []
var pulled := PackedFloat32Array([0, 0, 0, 0, 0])

var _serif: Font
var _hand: Font
var _bold: Font


func _init() -> void:
	size = SIZE
	_serif = Lettering.font("serif")
	_hand = Lettering.font("hand")
	_bold = Lettering.font("serif_bold")


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("e3d3ac"))
	var slip := fposmod(time * PACE, 160.0)
	for i: int in 6: # Laid paper, moving.
		draw_rect(Rect2(0, i * 160.0 - 160.0 + slip, SIZE.x, 1.5), Color(0.5, 0.4, 0.25, 0.18))
	for i: int in 6:
		draw_line(Vector2(LEFT + i * LANE, 0), Vector2(LEFT + i * LANE, SIZE.y), Color(0.35, 0.25, 0.15, 0.35), 2.0)
	if going:
		_draw_cues()
	else:
		_draw_title()
	_draw_foot()


func _draw_cues() -> void:
	var cues: Array = program.cues
	for i: int in cues.size():
		if String(cues[i][-1]) == "on": # A ribbon as long as the wind or the rain should last.
			var lane := lanes.find(StringName(cues[i][1]))
			var to := time + 20.0
			for j: int in range(i + 1, cues.size()):
				if cues[j][1] == cues[i][1]:
					to = float(cues[j][0])
					break
			var low := minf(_down(float(cues[i][0])), SIZE.y)
			var high := maxf(_down(to), 0.0)
			if low > high:
				draw_rect(Rect2(_middle(lane) - 13.0, high, 26.0, low - high), Color(0.35, 0.42, 0.52, 0.45))
	for i: int in cues.size():
		var y := _down(float(cues[i][0]))
		if y < -40.0 or y > SIZE.y + 40.0:
			continue
		var lane := lanes.find(StringName(cues[i][1]))
		var at := Vector2(_middle(lane), y)
		var ink := INK
		match marks[i]:
			2:
				ink = Color("3c6a35")
			1:
				ink = Color("8a6a1e")
			-1:
				ink = Color(FADED, 0.6)
		draw_circle(at, 27.0, Color("e3d3ac"))
		draw_arc(at, 27.0, 0, TAU, 32, ink, 4.0)
		_icon(lane, at, ink)
		if cues[i].size() > 2:
			_text(_bold, String(cues[i][2]).to_upper(), at + Vector2(0, -34), 22, ink, true)
		if marks[i] == 2:
			draw_polyline(PackedVector2Array([at + Vector2(26, 0), at + Vector2(36, 12), at + Vector2(54, -20)]), ink, 5.0)
		elif marks[i] == -1:
			draw_line(at + Vector2(-30, 14), at + Vector2(30, -14), RED, 4.0)
	for line: Array in program.said:
		if String(line[2]).is_empty():
			continue
		var y := _down(float(line[0]))
		if y < -20.0 or y > SIZE.y + 220.0:
			continue
		# The words run upward from the moment they are spoken, as the paper does.
		var text := Voice.text_of("rome_heavens/" + String(line[1]))
		var rows := text.split("\n")
		var top := y - 30.0 * _rows(rows)
		_text(_bold, String(line[2]), Vector2(WORDS, top - 8.0), 21, RED)
		draw_multiline_string(_serif, Vector2(WORDS, top + 20.0), text, HORIZONTAL_ALIGNMENT_LEFT, SIZE.x - WORDS - 16.0, 25, -1, INK)


## How many rows a speech takes in the narrow column.
func _rows(rows: PackedStringArray) -> int:
	var count := 0
	for row: String in rows:
		count += ceili(_serif.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x / (SIZE.x - WORDS - 40.0))
	return count


func _draw_title() -> void:
	_text(_bold, "THE STORM", Vector2(LEFT + LANE * 2.5, 92), 58, RED, true)
	_text(_serif, "for Act I, Scene III", Vector2(LEFT + LANE * 2.5, 134), 32, INK, true)
	var y := 196.0
	for note: String in notes:
		_text(_hand, note, Vector2(LEFT + LANE * 2.5, y), 38, Color("25356b"), true)
		y += 46.0
	_text(_bold, "ROPES", Vector2(WORDS, 60), 24, RED)
	for i: int in 5:
		_text(_serif, "%d   %s" % [i + 1, ["The wind. Pull, and pull to stop.", "The rain. The same.", "A cannonball, down the run.", "The thunder sheet.", "Lightning."][i]], Vector2(WORDS, 98 + i * 34), 19, INK)
	_text(_serif, "Pull when a cue", Vector2(WORDS, 306), 24, INK)
	_text(_serif, "meets the thread.", Vector2(WORDS, 336), 24, INK)
	_text(_bold, "Q BEGINS", Vector2(WORDS, 392), 30, RED)


func _draw_foot() -> void:
	draw_rect(Rect2(0, THREAD + 44, SIZE.x, SIZE.y - THREAD - 44), Color("cdb989"))
	for i: int in 5:
		var at := Vector2(_middle(i), THREAD + 92)
		if i == chosen:
			draw_rect(Rect2(LEFT + i * LANE + 5, THREAD + 50, LANE - 10, 84), Color(0.55, 0.14, 0.09, 0.16))
		if pulled[i] > 0.0:
			draw_rect(Rect2(LEFT + i * LANE + 5, THREAD + 50, LANE - 10, 84), Color(0.55, 0.14, 0.09, 0.5 * pulled[i]))
		_icon(i, at + Vector2(24, -6), INK)
		_text(_bold, str(i + 1), at + Vector2(-26, 8), 38, RED, true)
		_text(_bold, NAMES[i], at + Vector2(0, 38), 19, INK, true)
	draw_line(Vector2(0, THREAD), Vector2(SIZE.x, THREAD), RED, 5.0)
	draw_line(Vector2(0, THREAD + 3), Vector2(SIZE.x, THREAD + 3), Color(0, 0, 0, 0.25), 2.0)


func _down(at: float) -> float:
	return THREAD - (at - time) * PACE


func _middle(lane: int) -> float:
	return LEFT + (lane + 0.5) * LANE


func _text(font: Font, text: String, at: Vector2, points: int, color: Color, centered := false) -> void:
	if centered:
		at.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x / 2.0
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, color)


## Wind, rain, shot, sheet and fire, each in a few strokes of the pen.
func _icon(lane: int, at: Vector2, ink: Color) -> void:
	match lane:
		0:
			for i: int in 3:
				draw_polyline(PackedVector2Array([at + Vector2(-15, -8 + i * 8), at + Vector2(-5, -11 + i * 8), at + Vector2(5, -5 + i * 8), at + Vector2(15, -8 + i * 8)]), ink, 3.0)
		1:
			for i: int in 4:
				draw_line(at + Vector2(-10 + i * 8, -10 + 5 * (i % 2)), at + Vector2(-15 + i * 8, 6 + 5 * (i % 2)), ink, 3.0)
		2:
			draw_circle(at + Vector2(2, -2), 9.0, ink)
			draw_line(at + Vector2(-16, 6), at + Vector2(16, 12), ink, 3.0)
		3:
			draw_polyline(PackedVector2Array([at + Vector2(-10, -13), at + Vector2(10, -13), at + Vector2(13, 12), at + Vector2(4, 8), at + Vector2(-4, 13), at + Vector2(-12, 9), at + Vector2(-10, -13)]), ink, 3.0)
		4:
			draw_colored_polygon(PackedVector2Array([at + Vector2(4, -17), at + Vector2(-11, 3), at + Vector2(-1, 2), at + Vector2(-5, 17), at + Vector2(11, -4), at + Vector2(1, -3)]), ink)
