class_name WeatherMap
extends Control
## The forecast behind the weather presenter. Every page of it says dusk.

signal turned

const WALLS := &"tv_weather_wall"
const PAGES: Array[String] = ["Tonight", "The region", "Tomorrow", "The week", "Winds aloft", "Stay with us"]
const SEA := Color("#14213d")
const LAND := Color("#2f6f73")
const CREAM := Color("#e2d8c2")
const ORANGE := Color("#d06a28")
const MUSTARD := Color("#c79a3a")
## The island, drawn tilted the way maps like it, north up.
const ISLAND: Array[Vector2] = [
	Vector2(196, 22), Vector2(212, 30), Vector2(206, 58), Vector2(222, 74), Vector2(218, 108), Vector2(204, 136),
	Vector2(196, 168), Vector2(194, 196), Vector2(176, 222), Vector2(158, 246), Vector2(146, 240), Vector2(142, 214),
	Vector2(150, 178), Vector2(162, 140), Vector2(172, 100), Vector2(184, 58),
]

var page := 0

var _clock := 0.0
var _wait := 0.0


func _init() -> void:
	page = clampi(int(Facts.value("tv_studio.map", 0)), 0, PAGES.size() - 1)


func turn(step: int) -> void:
	page = posmod(page + step, PAGES.size())
	Facts.put("tv_studio.map", page)
	queue_redraw()
	turned.emit()


func heading() -> String:
	return PAGES[page]


func _process(delta: float) -> void:
	_clock += delta
	_wait -= delta
	if _wait <= 0.0 and (get_viewport() as SubViewport) != null \
			and (get_viewport() as SubViewport).render_target_update_mode != SubViewport.UPDATE_DISABLED:
		_wait = 0.1 # Drawn like limited animation, because it was.
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 480, 270), SEA)
	for i: int in 12: # Slow water.
		var y := 14.0 + i * 24.0
		var line := PackedVector2Array()
		for x: int in range(0, 481, 20):
			line.append(Vector2(x, y + sin(x * 0.05 + _clock * 0.6 + i) * 2.0))
		draw_polyline(line, Color("#1c2f52"), 1.5)
	match page:
		0:
			_tonight()
		1:
			_region()
		2:
			_tomorrow()
		3:
			_week()
		4:
			_winds()
		5:
			_stay()
	_band()


func _tonight() -> void:
	_island(Vector2(-30, 0), 1.0)
	for place: Array in [["INWOOD", 186, 40], ["HARLEM", 190, 92], ["MIDTOWN", 168, 146], ["THE VILLAGE", 150, 190], ["BATTERY", 128, 232]]:
		var at := Vector2(place[1] - 30.0, place[2])
		_pin(at, "59")
		_say(at + Vector2(-118, 4), place[0], 11, CREAM, HORIZONTAL_ALIGNMENT_RIGHT, 100)
	_pin(Vector2(166, 128), "60", ORANGE)
	_say(Vector2(182, 132), "THIS DESK", 11, MUSTARD)
	_sun(Vector2(410, 118), 34.0)
	_say(Vector2(330, 158), "DUSK", 26, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 160)
	_say(Vector2(330, 178), "then more of it", 13, ORANGE, HORIZONTAL_ALIGNMENT_CENTER, 160)


func _region() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(150, 0), Vector2(128, 90), Vector2(96, 160), Vector2(104, 270), Vector2(0, 270)]), LAND)
	draw_colored_polygon(PackedVector2Array([Vector2(170, 0), Vector2(480, 0), Vector2(480, 60), Vector2(300, 82), Vector2(186, 110)]), LAND)
	draw_colored_polygon(PackedVector2Array([Vector2(172, 164), Vector2(300, 118), Vector2(480, 100), Vector2(480, 146), Vector2(330, 172), Vector2(190, 194)]), LAND)
	_island(Vector2(106, 62), 0.34)
	var eye := Vector2(160, 117)
	for i: int in 6: # The rings close in on one address.
		var radius := fposmod(210.0 - _clock * 7.0 + i * 38.0, 228.0)
		draw_arc(eye, radius, 0, TAU, 60, Color(CREAM, clampf(radius / 60.0, 0.0, 0.8) * (1.0 - radius / 240.0)), 1.6)
	draw_circle(eye, 11, ORANGE)
	_say(eye + Vector2(-20, 6), "L", 17, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 40)
	_say(Vector2(300, 30), "A LOW IS SITTING", 13, CREAM)
	_say(Vector2(300, 47), "ON THE BUILDING", 13, CREAM)
	_say(Vector2(300, 205), "It looks comfortable.", 12, MUSTARD)


func _tomorrow() -> void:
	var hours: Array[String] = ["6 AM", "NOON", "3 PM", "6 PM"]
	for i: int in 4:
		var x := 30.0 + i * 110.0
		draw_rect(Rect2(x, 60, 96, 132), Color("#1b2d50"))
		draw_rect(Rect2(x, 60, 96, 22), LAND)
		_say(Vector2(x, 76), hours[i], 13, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 96)
		_sun(Vector2(x + 48, 130), 20.0)
		_say(Vector2(x, 160), "DUSK", 16, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 96)
		_say(Vector2(x, 180), "59" if i < 3 else "still", 13, ORANGE, HORIZONTAL_ALIGNMENT_CENTER, 96)


func _week() -> void:
	var days: Array[String] = ["TUE", "WED", "THU", "THU", "THU", "FRI", ""]
	for i: int in 7:
		var x := 16.0 + i * 64.0
		draw_rect(Rect2(x, 66, 58, 120), Color("#1b2d50") if i < 6 else Color(SEA, 0.6))
		if i == 6:
			_say(Vector2(x, 132), "soon", 13, Color(CREAM, 0.5), HORIZONTAL_ALIGNMENT_CENTER, 58)
			continue
		_say(Vector2(x, 86), days[i], 15, MUSTARD if days[i] == "THU" else CREAM, HORIZONTAL_ALIGNMENT_CENTER, 58)
		_sun(Vector2(x + 29, 128), 15.0)
		_say(Vector2(x, 160), "59", 17, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 58)
		_say(Vector2(x, 177), "dusk", 11, ORANGE, HORIZONTAL_ALIGNMENT_CENTER, 58)


func _winds() -> void:
	var floors: Array = [["60", "West, 20", 1.0], ["50", "West, 15", 0.8], ["47", "Humming", 0.35], ["46", "Footsteps", 0.15], ["45", "Calm. Breathing.", 0.0], ["40", "West, 5", 0.4], ["1", "Revolving", 0.6]]
	draw_rect(Rect2(60, 44, 56, 168), Color("#0f1a30"))
	for i: int in floors.size():
		var y := 60.0 + i * 23.0
		var here := i == 4
		if here:
			draw_rect(Rect2(60, y - 11, 56, 20), ORANGE)
		for w: int in 4:
			draw_rect(Rect2(66 + w * 12, y - 5, 7, 9), CREAM if here else MUSTARD.darkened(0.25 + 0.15 * ((w * 3 + i) % 4)))
		_say(Vector2(14, y + 5), floors[i][0], 14, CREAM, HORIZONTAL_ALIGNMENT_RIGHT, 38)
		_say(Vector2(128, y + 5), floors[i][1], 14, ORANGE if here else CREAM)
		var strength: float = floors[i][2]
		for k: int in 3:
			if strength > 0.0:
				var x := 270.0 + fposmod(k * 66.0 + _clock * 60.0 * strength, 200.0)
				draw_line(Vector2(x, y), Vector2(x + 26, y), CREAM, 2)
				draw_line(Vector2(x + 26, y), Vector2(x + 19, y - 5), CREAM, 2)
				draw_line(Vector2(x + 26, y), Vector2(x + 19, y + 5), CREAM, 2)


func _stay() -> void:
	_island(Vector2(90, 0), 1.0)
	draw_circle(Vector2(264, 134), 5.0 + 1.5 * sin(_clock * 3.0), ORANGE)
	draw_arc(Vector2(264, 134), 12.0 + fposmod(_clock * 14.0, 40.0), 0, TAU, 40, Color(ORANGE, 0.7), 2)
	_say(Vector2(24, 96), "YOU ARE HERE", 26, CREAM)
	_say(Vector2(24, 120), "Expected to continue", 14, ORANGE)


func _island(at: Vector2, size_of: float) -> void:
	var outline := PackedVector2Array()
	for point: Vector2 in ISLAND:
		outline.append(at + point * size_of)
	draw_colored_polygon(outline, LAND)
	outline.append(outline[0])
	draw_polyline(outline, CREAM, 2.0 * size_of)


func _pin(at: Vector2, words: String, tint := SEA) -> void:
	draw_circle(at, 12, tint)
	draw_arc(at, 12, 0, TAU, 24, CREAM, 1.5)
	_say(at + Vector2(-14, 5), words, 13, CREAM, HORIZONTAL_ALIGNMENT_CENTER, 28)


## The station's star, half under its line.
func _sun(at: Vector2, radius: float) -> void:
	var half := PackedVector2Array()
	for i: int in 25:
		half.append(at + Vector2(cos(PI * i / 24.0), -sin(PI * i / 24.0)) * radius)
	draw_colored_polygon(half, ORANGE)
	draw_line(at + Vector2(-radius * 1.35, 1), at + Vector2(radius * 1.35, 1), CREAM, 2.5)


func _band() -> void:
	draw_rect(Rect2(0, 228, 480, 42), Color("#0f1a30"))
	for i: int in 3:
		draw_rect(Rect2(0, 222 + i * 4, 480, 4), [ORANGE, MUSTARD, LAND][i])
	_say(Vector2(18, 258), PAGES[page].to_upper(), 20, CREAM)
	_say(Vector2(262, 257), "CHANNEL 45  5:59", 15, MUSTARD, HORIZONTAL_ALIGNMENT_RIGHT, 200)


func _say(at: Vector2, words: String, points: int, tint: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string(Lettering.font("bold"), at, words, align, width, points, tint)
