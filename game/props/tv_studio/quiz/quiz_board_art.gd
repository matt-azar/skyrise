class_name QuizBoardArt
extends Control
## Draws the question board of Top Floor, 1024 by 576.

const WIDE := 1024.0
const TALL := 576.0
const NAVY := Color("#14213d")
const DEEP := Color("#0c1528")
const ORANGE := Color("#e07a2c")
const CREAM := Color("#f3ead3")
const RIGHT := Color("#3f9f6a")
const WRONG := Color("#a83a2c")

var kind := "idle"
var heading := ""
var body := ""
var count := ""
var answers: Array = []
var chosen := -1
var right := -1
var struck: Array[int] = []
var levels: Array[int] = [0, 0, 0]

var _bold := Lettering.font("bold")
var _plain := Lettering.font("sign")
var _deco := Lettering.font("deco")


func _init() -> void:
	size = Vector2(WIDE, TALL)


func _draw() -> void:
	draw_rect(Rect2(0, 0, WIDE, TALL), NAVY)
	if kind == "idle" or kind == "final":
		_draw_title()
		return
	_draw_stripes(730.0 if kind == "question" else 1024.0)
	_panel(Rect2(40, 26, 560, 62), ORANGE, 31)
	draw_string(_bold, Vector2(70, 72), heading, HORIZONTAL_ALIGNMENT_LEFT, 510, 40, CREAM)
	if kind == "question":
		draw_string(_bold, Vector2(700, 72), count, HORIZONTAL_ALIGNMENT_RIGHT, 280, 36, CREAM)
		_wrapped(body, Rect2(48, 100, WIDE - 96, 182), 60)
	if kind == "choices":
		for i: int in answers.size():
			_card(i, Rect2(150, 132 + i * 112, WIDE - 300, 94), 50)
	elif answers.size() == 2:
		for i: int in 2:
			_card(i, Rect2(60 + i * 460, 310, 440, 130), 58)
	else:
		for i: int in answers.size():
			_card(i, Rect2(36 + (i % 2) * 482, 292 + (i / 2) * 94, 470, 82), 44)
	_draw_scores()


func _draw_title() -> void:
	# The station's evening star, sinking behind its line.
	var middle := Vector2(WIDE / 2.0, 300)
	for i: int in 18:
		var a := PI + PI * i / 18.0
		var b := PI + PI * (i + 0.5) / 18.0
		draw_colored_polygon(PackedVector2Array([middle, middle + Vector2(cos(a), sin(a)) * 900.0, middle + Vector2(cos(b), sin(b)) * 900.0]), DEEP)
	for ring: Array in [[205.0, QuizSet.TEAL], [180.0, QuizSet.MUSTARD], [155.0, ORANGE], [130.0, NAVY], [118.0, ORANGE]]:
		draw_circle(middle, ring[0], ring[1])
	draw_rect(Rect2(0, 300, WIDE, TALL - 300), NAVY)
	draw_rect(Rect2(130, 298, WIDE - 260, 8), CREAM)
	draw_string(_deco, Vector2(0, 416), heading, HORIZONTAL_ALIGNMENT_CENTER, WIDE, 104, CREAM)
	draw_string(_plain if kind == "idle" else _deco, Vector2(0, 512 if kind == "final" else 486), body, HORIZONTAL_ALIGNMENT_CENTER, WIDE, 42 if kind == "idle" else 84, ORANGE)


func _draw_stripes(end: float) -> void:
	for i: int in 3:
		var tint: Color = [ORANGE, QuizSet.MUSTARD, QuizSet.TEAL][i]
		draw_rect(Rect2(560, 40 + i * 13, end - 560, 9), tint.darkened(0.45))


func _draw_scores() -> void:
	draw_rect(Rect2(0, 496, WIDE, 80), DEEP)
	for i: int in 3:
		var at := WIDE / 3.0 * i
		draw_string(_plain, Vector2(at + 50, 549), QuizSet.NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, 140, 34, CREAM)
		draw_string(_bold, Vector2(at + 170, 554), QuizSet.floor_name(levels[i]), HORIZONTAL_ALIGNMENT_LEFT, 150, 50, QuizSet.COLORS[i])


func _card(i: int, at: Rect2, points: int) -> void:
	var fill := CREAM
	var ink := NAVY
	if i in struck:
		fill = DEEP
		ink = CREAM.darkened(0.6)
	elif right >= 0 and i == right:
		fill = RIGHT
		ink = CREAM
	elif right >= 0 and i == chosen:
		fill = WRONG
		ink = CREAM
	elif right >= 0:
		fill = CREAM.darkened(0.55)
	elif i == chosen:
		fill = QuizSet.MUSTARD
	_panel(at, fill, 18)
	var middle := at.position + Vector2(at.size.y * 0.52, at.size.y / 2.0)
	draw_circle(middle, at.size.y * 0.34, NAVY if fill != DEEP else NAVY.lightened(0.1))
	draw_string(_bold, middle + Vector2(-40, points * 0.33), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 80, points, CREAM)
	var room := at.size.x - at.size.y * 1.05 - 14.0
	var text := String(answers[i])
	while points > 16 and _bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > room:
		points -= 1
	draw_string(_bold, Vector2(at.position.x + at.size.y * 1.05, middle.y + points * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, room + 4, points, ink)


func _wrapped(text: String, at: Rect2, points: int) -> void:
	while points > 20 and _plain.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, at.size.x, points).y > at.size.y:
		points -= 2
	var used := _plain.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, at.size.x, points)
	draw_multiline_string(_plain, at.position + Vector2(0, (at.size.y - used.y) / 2.0 + _plain.get_ascent(points)), text, HORIZONTAL_ALIGNMENT_CENTER, at.size.x, points, -1, CREAM)


func _panel(at: Rect2, fill: Color, corner: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(corner)
	draw_style_box(style, at)
