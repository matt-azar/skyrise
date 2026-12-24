class_name TvSlate
extends Control
## The character generator's picture: title cards, a clock, tonight's shows.
## The words on each page can be typed over.

const NAVY := Color("#14213d")
const DEEP := Color("#0d162b")
const ORANGE := Color("#e07a2c")
const MUSTARD := Color("#c79a3a")
const TEAL := Color("#2f8a8e")
const CREAM := Color("#f3ead3")
const PAGES: Array[StringName] = [&"title", &"clock", &"stand_by", &"right_back", &"tonight", &"good_night"]
const NAMES: Dictionary[StringName, String] = {
	&"title": "Title card", &"clock": "Program clock", &"stand_by": "Please stand by",
	&"right_back": "We'll be right back", &"tonight": "Tonight's shows", &"good_night": "Good night",
}
const WORDS: Dictionary[StringName, Array] = {
	&"title": ["Evening Edition", "The news at six"],
	&"clock": ["Evening Edition", "Show 11,602   Take 1"],
	&"stand_by": ["Please stand by", "We are having technical difficulties"],
	&"right_back": ["We'll be right back", "Stay with us"],
	&"tonight": ["Tonight on 45", ""],
	&"good_night": ["Good night", "Channel 45 will be here in the morning"],
}
const SHOWS: Array[Array] = [
	["6:00", "Evening Edition"], ["7:00", "Captain Tuesday"], ["7:30", "The Lamplighters"], ["8:00", "Supper for One"],
	["9:00", "Movie: A Room Facing East"], ["11:00", "Evening Edition"], ["11:30", "Evening Edition"],
]
const LONGEST := 30

var page: StringName = &"title"
var lines: Dictionary[StringName, Array] = {}
## Which line is being typed, or -1 while nobody is at the keyboard.
var typing := -1:
	set(value):
		typing = value
		queue_redraw()

var _tick := -1


func _init() -> void:
	for id: StringName in PAGES:
		lines[id] = WORDS[id].duplicate()


func turn_to(id: StringName) -> void:
	page = id
	typing = mini(typing, line_count() - 1)
	queue_redraw()


func line_count() -> int:
	return 1 if page == &"tonight" else 2


func type(letter: String) -> void:
	var now: String = lines[page][maxi(typing, 0)]
	if now.length() < LONGEST:
		lines[page][maxi(typing, 0)] = now + letter
	queue_redraw()


func rub_out() -> void:
	var now: String = lines[page][maxi(typing, 0)]
	lines[page][maxi(typing, 0)] = now.left(-1)
	queue_redraw()


func clear() -> void:
	for i: int in line_count():
		lines[page][i] = ""
	typing = mini(typing, 0)
	queue_redraw()


func start_over() -> void:
	lines[page] = WORDS[page].duplicate()
	queue_redraw()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec() / 500
	if now != _tick:
		_tick = now
		queue_redraw()


## Seconds past 5:59. It never gets to six.
static func seconds() -> int:
	return int(Time.get_ticks_msec() / 1000.0) % 60


func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), NAVY)
	match page:
		&"title":
			_bands(196)
			_star(Vector2(240, 66), 24)
			_text(0, 132, 34, CREAM, "bold")
			_text(1, 164, 18, MUSTARD, "sign")
		&"clock":
			_clock_page()
		&"stand_by":
			for i: int in 7:
				draw_arc(Vector2(240, 270), 300.0 - i * 13.0, PI, TAU, 64, [ORANGE, MUSTARD, TEAL, DEEP, DEEP, DEEP, DEEP][i], 12.0)
			_text(0, 150, 36, CREAM, "script")
			_text(1, 186, 15, CREAM, "sign")
		&"right_back":
			for i: int in 3:
				draw_arc(Vector2(0, 270), 330.0 - i * 26.0, -PI / 2.0, 0, 64, [ORANGE, MUSTARD, TEAL][i], 26.0)
			_star(Vector2(412, 52), 20)
			_text(0, 146, 34, CREAM, "round")
			_text(1, 182, 18, CREAM, "sign")
		&"tonight":
			draw_rect(Rect2(0, 0, 480, 52), ORANGE)
			_text(0, 37, 28, CREAM, "bold")
			for i: int in SHOWS.size():
				var y := 82.0 + i * 27.0
				draw_string(Lettering.font("bold"), Vector2(40, y), SHOWS[i][0], HORIZONTAL_ALIGNMENT_RIGHT, 66, 19, MUSTARD)
				draw_string(Lettering.font("sign"), Vector2(124, y), SHOWS[i][1], HORIZONTAL_ALIGNMENT_LEFT, 330, 19, CREAM)
		&"good_night":
			draw_rect(Rect2(0, 0, 480, 270), DEEP)
			_star(Vector2(240, 176), 40)
			draw_rect(Rect2(0, 186, 480, 84), DEEP)
			draw_line(Vector2(70, 186), Vector2(410, 186), CREAM, 2)
			_text(0, 98, 38, CREAM, "script")
			_text(1, 222, 15, MUSTARD, "sign")


func _clock_page() -> void:
	draw_rect(Rect2(0, 0, 480, 270), DEEP)
	var middle := Vector2(130, 135)
	draw_circle(middle, 98, CREAM)
	draw_circle(middle, 92, NAVY)
	for i: int in 60:
		var way := Vector2.UP.rotated(i * TAU / 60.0)
		draw_line(middle + way * (74 if i % 5 == 0 else 82), middle + way * 88, CREAM, 3.0 if i % 5 == 0 else 1.0)
	draw_line(middle, middle + Vector2.UP.rotated(TAU * (5.983 / 12.0)) * 46, CREAM, 7)
	draw_line(middle, middle + Vector2.UP.rotated(TAU * 59.0 / 60.0) * 70, CREAM, 5)
	draw_line(middle, middle + Vector2.UP.rotated(TAU * seconds() / 60.0) * 80, ORANGE, 2)
	draw_circle(middle, 6, ORANGE)
	var lefts: Array[float] = [250.0]
	_text(0, 104, 22, CREAM, "bold", lefts[0], 216)
	_text(1, 130, 14, MUSTARD, "sign", lefts[0], 216)
	draw_string(Lettering.font("terminal"), Vector2(250, 186), "5:59:%02d" % seconds(), HORIZONTAL_ALIGNMENT_LEFT, 220, 44, ORANGE)


func _bands(y: float) -> void:
	for i: int in 3:
		draw_rect(Rect2(0, y + i * 14, 480, 14), [ORANGE, MUSTARD, TEAL][i])


## The evening star, sinking behind its line.
func _star(at: Vector2, radius: float) -> void:
	draw_circle(at, radius, ORANGE)
	draw_rect(Rect2(at.x - radius - 2, at.y + radius * 0.35, radius * 2 + 4, radius), NAVY)
	draw_line(at + Vector2(-radius * 2.2, radius * 0.35), at + Vector2(radius * 2.2, radius * 0.35), CREAM, 2)


func _text(which: int, y: float, size_px: int, color: Color, font: String, x := 0.0, wide := 480.0) -> void:
	var line: String = lines[page][which]
	if typing == which and _tick % 2 == 0:
		line += "_"
	elif typing == which:
		line += " "
	var face := Lettering.font(font)
	while size_px > 9 and face.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x > wide - 24:
		size_px -= 1
	draw_string(face, Vector2(x, y), line, HORIZONTAL_ALIGNMENT_LEFT if x > 0.0 else HORIZONTAL_ALIGNMENT_CENTER, wide, size_px, color)
