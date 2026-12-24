extends Control
## The climate desk's pages: lamps, mist, fountain, night, a chart of the air
## and the watering log. It draws itself, and takes keys and the mouse.

signal clicked

const INK := Color("1f3d30")
const SOFT := Color("3f6b5c")
const FAINT := Color("c3c5ab")
const PAPER := Color("ece6d2")
const LIGHT := Color("f6f2e4")
const RUST := Color("a9583a")
const HEAD := 104.0
const LEFT := 282.0
const TAB := 92.0
const MAIN := Rect2(306, 124, 690, 596)
const ROW := 38.0
const LOG_ROWS := 11
const PAGES: Array[String] = ["Lamps", "Mist", "Fountain", "Night", "The air", "Log"]
const KEYS: Array[StringName] = [&"lamp", &"mist", &"fountain", &"night"]
const SWITCH: Array[Dictionary] = [{"value": true, "name": "On"}, {"value": false, "name": "Off"}]
const LAMPS: Array[Dictionary] = [
	{"value": "white", "name": "White", "note": "for leaves", "color": Color("fdf6dc")},
	{"value": "red", "name": "Red", "note": "for flowers", "color": Color("ff5cc0")},
	{"value": "blue", "name": "Blue", "note": "for seedlings", "color": Color("9fc4ff")},
	{"value": "off", "name": "Off", "note": "for the night", "color": Color("4b4f48")},
]

var climate: GreenhouseClimate
var page := 0
var choice := 0
var scroll := 0

var _spots: Array[Dictionary] = [] # What the mouse can press: rect and action.
var _over := -1
var _fonts: Dictionary[String, Font] = {} # Kept, or their letters would vanish.


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	show_page(0)


func show_page(number: int) -> void:
	page = posmod(number, PAGES.size())
	scroll = 0
	choice = 0
	var options := _options()
	for i: int in options.size():
		if options[i].value == _setting():
			choice = i
	queue_redraw()


## Sets what the page is about, by its place in the list.
func choose(number: int) -> void:
	if number < 0 or number >= _options().size():
		return
	choice = number
	climate.garden.put(KEYS[page], _options()[number].value)
	clicked.emit()
	queue_redraw()


func _options() -> Array[Dictionary]:
	if page == 0:
		return LAMPS
	if page < KEYS.size():
		return SWITCH
	return []


func _setting(number := page) -> Variant:
	if number >= KEYS.size():
		return null
	return climate.garden.value(KEYS[number], "white" if number == 0 else false)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var before := _over
		_over = _spot_at((event as InputEventMouseMotion).position)
		if _over != before:
			queue_redraw()
	elif event is InputEventMouseButton and event.is_pressed():
		var button := event as InputEventMouseButton
		match button.button_index:
			MOUSE_BUTTON_LEFT:
				var found := _spot_at(button.position)
				if found >= 0:
					(_spots[found].action as Callable).call()
			MOUSE_BUTTON_WHEEL_UP:
				_move(-1)
			MOUSE_BUTTON_WHEEL_DOWN:
				_move(1)
	elif event is InputEventKey and event.is_pressed():
		var number := Captions.picked(event)
		if number >= 0 and number < PAGES.size():
			_turn_to(number)
		elif event.is_action(&"ui_up") or event.is_action(&"forward"):
			_move(-1)
		elif event.is_action(&"ui_down") or event.is_action(&"back"):
			_move(1)
		elif event.is_action(&"ui_left") or event.is_action(&"left"):
			_turn_to(page - 1)
		elif event.is_action(&"ui_right") or event.is_action(&"right"):
			_turn_to(page + 1)
		elif not event.is_echo() and (event.is_action(&"ui_accept") or event.is_action(&"fire")):
			choose(choice)
		else:
			return
		accept_event()


func _turn_to(number: int) -> void:
	show_page(number)
	clicked.emit()


func _move(by: int) -> void:
	if page == 5:
		scroll = clampi(scroll + by, 0, maxi(climate.watering_log().size() - LOG_ROWS, 0))
	elif not _options().is_empty():
		choice = clampi(choice + by, 0, _options().size() - 1)
	queue_redraw()


func _spot_at(at: Vector2) -> int:
	for i: int in _spots.size():
		if (_spots[i].rect as Rect2).has_point(at):
			return i
	return -1


func _draw() -> void:
	_spots.clear()
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	draw_rect(Rect2(10, 10, size.x - 20, size.y - 20), INK, false, 2.0)
	draw_rect(Rect2(15, 15, size.x - 30, size.y - 30), SOFT, false, 1.0)
	_draw_head()
	for i: int in PAGES.size():
		_draw_tab(i)
	match page:
		0:
			_draw_options("Grow lamps", "Color of the lamps over the seedlings")
			_draw_lamp()
		1:
			_draw_options("Mist", "From the pipes under the roof")
			_draw_mist()
		2:
			_draw_options("Fountain", "Four jets, in the pond")
			_draw_fountain()
		3:
			_draw_options("Night", "For the flowers that open in the dark")
			_draw_night()
		4:
			_draw_air()
		5:
			_draw_log()


func _draw_head() -> void:
	_sprig(Vector2(58, 82), 52.0, INK)
	_say("The Verdigris Botanical Society", Vector2(92, 58), 33, INK, "serif_bold")
	_say("Climate of the conservatory", Vector2(93, 88), 22, SOFT, "serif")
	_say("%d\u00b0F" % roundi(climate.temperature), Vector2(size.x - 190, 72), 38, INK, "serif_bold", 150, HORIZONTAL_ALIGNMENT_RIGHT)
	_say("%d%% damp" % roundi(climate.humidity), Vector2(size.x - 190, 97), 20, SOFT, "serif", 150, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(30, HEAD + 6), Vector2(size.x - 30, HEAD + 6), INK, 2.0)
	draw_line(Vector2(30, HEAD + 10), Vector2(size.x - 30, HEAD + 10), SOFT, 1.0)


func _draw_tab(number: int) -> void:
	var rect := Rect2(30, 130 + number * (TAB + 6), LEFT - 30, TAB)
	var chosen := number == page
	_card(rect, INK if chosen else (LIGHT if _over == _spots.size() else PAPER), INK if chosen else FAINT)
	var ink := PAPER if chosen else INK
	draw_arc(rect.position + Vector2(38, TAB / 2.0), 19, 0, TAU, 32, ink, 1.6, true)
	_say(str(number + 1), rect.position + Vector2(18, TAB / 2.0 + 9), 25, ink, "serif_bold", 40, HORIZONTAL_ALIGNMENT_CENTER)
	var state := ""
	if number == 0:
		state = String(_setting(0)).capitalize()
	elif number < KEYS.size():
		state = "On" if _setting(number) else "Off"
	elif number == 5:
		state = "Up to date"
	_say(PAGES[number], rect.position + Vector2(74, TAB / 2.0 + (9 if state.is_empty() else -3)), 28, ink, "serif_bold")
	_say(state, rect.position + Vector2(75, TAB / 2.0 + 25), 21, Color(PAPER, 0.8) if chosen else SOFT, "serif")
	_spots.append({"rect": rect, "action": _turn_to.bind(number)})


func _draw_options(title: String, under: String) -> void:
	_title(title, under)
	var options := _options()
	for i: int in options.size():
		var rect := Rect2(MAIN.position + Vector2(8, 104 + i * 86), Vector2(286, 72))
		var on: bool = options[i].value == _setting()
		_card(rect, INK if on else (LIGHT if _over == _spots.size() else PAPER), INK)
		if i == choice:
			draw_rect(rect.grow(6), RUST, false, 2.5)
		var ink := PAPER if on else INK
		var from := rect.position + Vector2(22, 0)
		if options[i].has("color"):
			draw_circle(rect.position + Vector2(40, 36), 17, options[i].color, true, -1.0, true)
			draw_arc(rect.position + Vector2(40, 36), 17, 0, TAU, 32, ink, 2.0, true)
			from.x += 52
		_say(options[i].name, from + Vector2(0, 34 if options[i].has("note") else 45), 28, ink, "serif_bold")
		_say(options[i].get("note", ""), from + Vector2(0, 58), 20, Color(ink, 0.78), "serif")
		if on:
			_tick(rect.position + Vector2(rect.size.x - 34, 38), ink)
		_spots.append({"rect": rect, "action": choose.bind(i)})


func _draw_lamp() -> void:
	var frame := _picture()
	var color: Color = LAMPS[0].color
	for lamp: Dictionary in LAMPS:
		if lamp.value == _setting():
			color = lamp.color
	var top := frame.position + Vector2(frame.size.x / 2.0, 0)
	draw_line(top, top + Vector2(0, 74), INK, 3.0)
	if _setting() != "off":
		for i: int in 5:
			var spread := 40.0 + 30.0 * i
			draw_colored_polygon(PackedVector2Array([top + Vector2(-34, 116), top + Vector2(34, 116), top + Vector2(spread, 330), top + Vector2(-spread, 330)]),
					Color(color.darkened(0.12) if _setting() == "white" else color, 0.13))
	draw_colored_polygon(PackedVector2Array([top + Vector2(-16, 74), top + Vector2(16, 74), top + Vector2(64, 116), top + Vector2(-64, 116)]), INK)
	draw_circle(top + Vector2(0, 118), 12, color, true, -1.0, true)
	for i: int in 3:
		_sprig(top + Vector2(-78 + 78 * i, 330), 60.0 + 16.0 * (i % 2), INK if _setting() == "off" else SOFT.lerp(INK, 0.3))
	draw_line(top + Vector2(-130, 331), top + Vector2(130, 331), INK, 3.0)


func _draw_mist() -> void:
	var frame := _picture()
	var y := frame.position.y + 46
	draw_line(Vector2(frame.position.x + 20, y), Vector2(frame.end.x - 20, y), RUST, 7.0)
	var random := RandomNumberGenerator.new()
	random.seed = 3
	for i: int in 4:
		var at := Vector2(frame.position.x + 60 + i * 73, y)
		draw_line(at, at + Vector2(0, 16), RUST, 8.0)
		if _setting():
			for j: int in 34:
				var fall := random.randf()
				draw_circle(at + Vector2(random.randfn() * (6 + 26 * fall), 22 + 250 * fall), 2.0 + 3.0 * fall, Color(SOFT, 0.75 - 0.6 * fall), true, -1.0, true)
	if _setting():
		var left := ceili(climate.mist_left)
		_foot("Shuts by itself in %d:%02d" % [floori(left / 60.0), left % 60])
	else:
		_foot("The clockwork shuts it after ten minutes")


func _draw_fountain() -> void:
	var frame := _picture()
	var low := Vector2(frame.position.x + frame.size.x / 2.0, frame.position.y + 270)
	if _setting():
		for side: float in [-1.0, 1.0]:
			for i: int in 2:
				var arc := PackedVector2Array()
				for j: int in 17:
					var part := j / 16.0
					arc.append(low + Vector2(side * (16 + (72 + 44 * i) * part), -4.0 * (150 - 34 * i) * part * (1.0 - part) - 6))
				draw_polyline(arc, Color(SOFT, 0.85), 4.0, true)
	for i: int in 4:
		var half := 128.0 - i * 26.0
		draw_line(low + Vector2(-half, 14 + i * 13), low + Vector2(half, 14 + i * 13), Color(INK, 0.55 - 0.1 * i), 2.0, true)
	draw_line(low + Vector2(-142, 0), low + Vector2(142, 0), INK, 4.0)
	draw_rect(Rect2(low + Vector2(-10, -14), Vector2(20, 14)), RUST)
	var yours := (climate.garden.value(&"pond_coins", []) as Array).size()
	_foot("Coins on the bottom: %d. Thrown by you: %d" % [yours + 1, yours])


func _draw_night() -> void:
	var frame := _picture()
	var middle := frame.position + Vector2(frame.size.x / 2.0, 160)
	if _setting():
		draw_rect(frame.grow(-10), INK)
		draw_circle(middle, 66, Color("dfe8f4"), true, -1.0, true)
		draw_circle(middle + Vector2(28, -12), 58, INK, true, -1.0, true)
		var random := RandomNumberGenerator.new()
		random.seed = 9
		for i: int in 34:
			var at := frame.position + Vector2(random.randf_range(20, frame.size.x - 20), random.randf_range(20, frame.size.y - 80))
			if at.distance_to(middle) > 84:
				draw_circle(at, random.randf_range(1.0, 2.8), Color("dfe8f4", 0.8), true, -1.0, true)
	else:
		draw_circle(middle, 52, Color("d9a441"), true, -1.0, true)
		for i: int in 16:
			var way := Vector2.from_angle(TAU * i / 16.0)
			draw_line(middle + way * 64, middle + way * (92 if i % 2 == 0 else 80), Color("d9a441"), 4.0, true)
	for i: int in 5:
		_sprig(Vector2(frame.position.x + 44 + i * 62, frame.end.y - 14), 70.0 + 14.0 * (i % 2), Color("9fc4ff") if _setting() else SOFT)
	_foot("Day comes back when you leave")


func _draw_air() -> void:
	_title("The air", "The last %d minutes" % roundi(GreenhouseClimate.POINTS * GreenhouseClimate.STEP * GreenhouseClimate.STEPS_PER_POINT / 60.0))
	_draw_chart(Rect2(MAIN.position + Vector2(60, 136), Vector2(530, 180)), 0, "Damp", "%", 50.0, 100.0, 10.0)
	_draw_chart(Rect2(MAIN.position + Vector2(60, 378), Vector2(530, 180)), 1, "Warmth", "\u00b0F", 50.0, 90.0, 10.0)


func _draw_chart(rect: Rect2, column: int, title: String, unit: String, low: float, high: float, step: float) -> void:
	draw_rect(rect, LIGHT)
	var mark := low
	while mark <= high + 0.01:
		var y := remap(mark, low, high, rect.end.y, rect.position.y)
		draw_line(Vector2(rect.position.x, y), Vector2(rect.end.x, y), FAINT, 1.0)
		_say(str(roundi(mark)), Vector2(rect.position.x - 54, y + 6), 18, SOFT, "serif", 46, HORIZONTAL_ALIGNMENT_RIGHT)
		mark += step
	var line := PackedVector2Array()
	var last_mark := -100.0
	var points := climate.history
	for i: int in points.size():
		var x := remap(i, 0, points.size() - 1, rect.position.x, rect.end.x)
		line.append(Vector2(x, remap(clampf(points[i][column], low, high), low, high, rect.end.y, rect.position.y)))
		if not (points[i][2] as String).is_empty():
			draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), Color(RUST, 0.7), 1.5)
			if x - last_mark > 74.0: # No room for every name when they come fast.
				_say(points[i][2], Vector2(minf(x + 5, rect.end.x - 64), rect.position.y + 17), 17, RUST, "serif")
				last_mark = x
	draw_polyline(line, INK, 3.0, true)
	draw_circle(line[-1], 6, INK, true, -1.0, true)
	_say("%d%s" % [roundi(points[-1][column]), unit], line[-1] + Vector2(12, 8), 24, INK, "serif_bold")
	_say(title, rect.position + Vector2(0, -10), 22, INK, "serif_bold")
	draw_line(Vector2(rect.position.x, rect.end.y), rect.end, INK, 2.0)


func _draw_log() -> void:
	_title("Watering log", "%d plants" % GreenhouseClimate.EVERY_PLANT)
	var top := MAIN.position + Vector2(8, 104)
	var columns: Array[float] = [14, 330, 500]
	var names: Array[String] = ["When", "Watered", "Signed"]
	draw_rect(Rect2(top, Vector2(640, ROW)), INK)
	for i: int in 3:
		_say(names[i], top + Vector2(columns[i], 26), 21, PAPER, "serif_bold")
	var lines := climate.watering_log()
	for i: int in LOG_ROWS:
		var y := top.y + ROW * (i + 1)
		draw_line(Vector2(top.x, y + ROW), Vector2(top.x + 640, y + ROW), FAINT, 1.0)
		if i + scroll >= lines.size():
			continue
		var line := lines[i + scroll]
		var yours := line[2] == "you"
		for j: int in 3:
			_say(line[j], Vector2(top.x + columns[j], y + (30 if yours else 27)), 31 if yours else 22, SOFT.lerp(INK, 0.5) if yours else INK, "hand" if yours else "typed")
	for column: float in [316.0, 486.0]:
		draw_line(top + Vector2(column, 0), top + Vector2(column, ROW * (LOG_ROWS + 1)), FAINT, 1.0)
	if lines.size() > LOG_ROWS:
		var track := Rect2(top + Vector2(650, ROW), Vector2(8, ROW * LOG_ROWS))
		draw_rect(track, FAINT)
		var part := float(LOG_ROWS) / lines.size()
		draw_rect(Rect2(track.position + Vector2(0, track.size.y * scroll / lines.size()), Vector2(8, track.size.y * part)), INK)


func _title(title: String, under: String) -> void:
	_say(title, MAIN.position + Vector2(8, 46), 42, INK, "serif_bold")
	_say(under, MAIN.position + Vector2(9, 78), 23, SOFT, "serif")


## The frame for a page's picture, on its right.
func _picture() -> Rect2:
	var frame := Rect2(MAIN.position + Vector2(328, 98), Vector2(340, 400))
	draw_rect(frame, LIGHT)
	draw_rect(frame, INK, false, 2.0)
	return frame


func _foot(text: String) -> void:
	_say(text, MAIN.position + Vector2(8, 552), 24, INK, "serif")


func _card(rect: Rect2, fill: Color, edge: Color) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(2)
	box.set_corner_radius_all(8)
	draw_style_box(box, rect)


func _tick(at: Vector2, color: Color) -> void:
	draw_polyline(PackedVector2Array([at + Vector2(-10, 0), at + Vector2(-3, 8), at + Vector2(11, -10)]), color, 3.5, true)


## The Society's fern, standing on a point.
func _sprig(at: Vector2, height: float, color: Color) -> void:
	draw_line(at, at + Vector2(0, -height), color, maxf(height * 0.035, 1.5), true)
	for i: int in 6:
		var up := (0.2 + 0.14 * i) * height
		var long := height * (0.34 - 0.04 * i)
		for side: float in [-1.0, 1.0]:
			var from := at + Vector2(0, -up)
			var to := from + Vector2(side * long, -long * 0.6)
			var bulge := (to - from).orthogonal() * 0.2
			draw_colored_polygon(PackedVector2Array([from, from.lerp(to, 0.45) + bulge, to, from.lerp(to, 0.45) - bulge]), color)


func _say(text: String, at: Vector2, font_size: int, color: Color, font := "serif", width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	if not _fonts.has(font):
		_fonts[font] = Lettering.font(font)
	if not text.is_empty():
		draw_string(_fonts[font], at, text, align, width, font_size, color)
