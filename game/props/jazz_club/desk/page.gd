class_name LullDeskPage
extends Control
## The big sheet on the arranger's desk: four empty bars, a line for a title, the horns'
## parts copied out below, and labels to press along the bottom. The desk listens to `asked`.

signal asked(what: StringName)
signal touched(place: int) # A note was written here, so that it can be heard.
signal rubbed

const PIXELS := Vector2(1480, 868)
const INK := Color("3a3a46")
const LINES := Color("8d7f6c")
const RED := Color("a8321f")
const TOP := 206.0
const GAP := 26.0
const LEFT := 90.0
const FIRST := 296.0 # Where the first eighth is.
const RIGHT := 1410.0
const TITLE := Rect2(330, 34, 820, 84)
const HORNS := 448.0 # Where the copied parts begin.
const ROW := 74.0
const PARTS: Array[StringName] = [&"trumpet", &"clarinet", &"tenor", &"trombone"]
const LONGEST_TITLE := 30
const BUTTONS: Array[Array] = [ # Id, words, x, width.
	[&"length_1", "", 60, 74], [&"length_2", "", 142, 74], [&"length_4", "", 224, 74],
	[&"hear", "Hear it", 330, 150], [&"unison", "Horns together", 492, 190], [&"harmony", "Horns in harmony", 690, 212],
	[&"idea", "An idea", 922, 132], [&"clear", "Rub it all out", 1062, 158], [&"send", "Send it to the stand", 1232, 208],
]
const BUTTON_TOP := 776.0
const BUTTON_TALL := 62.0

var notes: Array = []
var title := ""
var length := 2
var harmony := true
## True once the parts have been copied out for the horns.
var copied := false
var key := 5
var typing := false
var playing := false
var at := -1.0 # The eighth being heard.
var sent := false

var _hover := Vector2i(-1, -1)
var _over := &""


func _init() -> void:
	size = PIXELS
	mouse_filter = Control.MOUSE_FILTER_STOP


## Writes a note, in place of whatever sounded at the same time. On a note that is there,
## rubs it out.
func write(eighth: int, place: int) -> void:
	for note: Array in notes:
		if int(note[0]) == eighth and int(note[1]) == place and int(note[2]) == length:
			notes.erase(note)
			_changed()
			rubbed.emit()
			return
	var long := mini(length, LullDeskMusic.EIGHTHS - eighth)
	notes = notes.filter(func(note: Array) -> bool: return int(note[0]) >= eighth + long or int(note[0]) < eighth)
	for note: Array in notes:
		if int(note[0]) < eighth and int(note[0]) + int(note[2]) > eighth:
			note[2] = eighth - int(note[0])
	notes.append([eighth, place, long])
	notes.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	_changed()
	touched.emit(place)


## Moves the pencil by hand rather than by mouse.
func aim(step: Vector2i) -> void:
	_hover = Vector2i(0, LullDeskMusic.home(key)) if _hover.x < 0 else Vector2i(posmod(_hover.x + step.x, LullDeskMusic.EIGHTHS), clampi(_hover.y + step.y, 0, LullDeskMusic.PLACES - 1))
	queue_redraw()


## Writes where the pencil is.
func put() -> void:
	if _hover.x >= 0:
		write(_hover.x, _hover.y)


func rub(eighth: int) -> void:
	for note: Array in notes:
		if int(note[0]) <= eighth and int(note[0]) + int(note[2]) > eighth:
			notes.erase(note)
			_changed()
			rubbed.emit()
			return


func _changed() -> void:
	sent = false
	queue_redraw()


## The eighth and the place under a point, or (-1, -1).
static func spot(point: Vector2) -> Vector2i:
	var place := roundi(1.0 - (point.y - TOP - 4.0 * GAP) / (GAP / 2.0))
	var eighth := floori((point.x - FIRST) / step_wide())
	if place < -1 or place > LullDeskMusic.PLACES or eighth < 0 or eighth >= LullDeskMusic.EIGHTHS:
		return Vector2i(-1, -1)
	return Vector2i(eighth, clampi(place, 0, LullDeskMusic.PLACES - 1))


static func step_wide() -> float:
	return (RIGHT - FIRST) / LullDeskMusic.EIGHTHS


## Where a spot is on the page, for tests.
static func point_of(eighth: int, place: int) -> Vector2:
	return Vector2(FIRST + (eighth + 0.5) * step_wide(), LullDeskMusic.height_of(place, TOP, GAP))


static func button_middle(id: StringName) -> Vector2:
	for button: Array in BUTTONS:
		if button[0] == id:
			return Vector2(float(button[2]) + float(button[3]) / 2.0, BUTTON_TOP + BUTTON_TALL / 2.0)
	return Vector2.ZERO


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		var now := spot(motion.position)
		var over := _button_at(motion.position)
		if now != _hover or over != _over:
			_hover = now
			_over = over
			queue_redraw()
		return
	var click := event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	accept_event()
	if click.button_index == MOUSE_BUTTON_LEFT:
		var button := _button_at(click.position)
		if button != &"":
			asked.emit(button)
		elif TITLE.grow(8.0).has_point(click.position):
			asked.emit(&"title")
		else:
			if typing:
				asked.emit(&"title_done")
			var where := spot(click.position)
			if where.x >= 0:
				write(where.x, where.y)
	elif click.button_index == MOUSE_BUTTON_RIGHT:
		var where := spot(click.position)
		if where.x >= 0:
			rub(where.x)
	elif click.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var all: Array[int] = [1, 2, 4]
		length = all[posmod(all.find(length) + (1 if click.button_index == MOUSE_BUTTON_WHEEL_UP else -1), 3)]
		queue_redraw()


func _button_at(point: Vector2) -> StringName:
	if point.y < BUTTON_TOP or point.y > BUTTON_TOP + BUTTON_TALL:
		return &""
	for button: Array in BUTTONS:
		if point.x >= float(button[2]) and point.x <= float(button[2]) + float(button[3]):
			return button[0]
	return &""


# --- Drawing

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, PIXELS), Color("efe6cf"))
	for i: int in 26: # Fibers and a little age.
		var y := fposmod(i * 173.3, PIXELS.y)
		draw_line(Vector2(fposmod(i * 379.0, PIXELS.x), y), Vector2(fposmod(i * 379.0, PIXELS.x) + 60.0, y + 3.0), Color(0.5, 0.4, 0.25, 0.07), 2.0)
	draw_arc(Vector2(1322, 118), 58.0, 0.3, 5.7, 48, Color(0.45, 0.28, 0.14, 0.16), 5.0, true) # Coffee.
	_draw_title()
	LullDeskMusic.draw_staff(self, LEFT, RIGHT, TOP, GAP, key, LINES, 4, FIRST - 14.0)
	for i: int in LullDeskMusic.EIGHTHS:
		var x := FIRST + (i + 0.5) * step_wide()
		if i % 2 == 0:
			draw_circle(Vector2(x, TOP + 6.2 * GAP), 3.0 if i % 8 else 5.0, Color(LINES, 0.6), true, -1.0, true)
	for i: int in 4:
		_write(str(i + 1), "typed", 18, Vector2(FIRST - 4.0 + i * 8.0 * step_wide(), TOP - 1.9 * GAP), LINES)
	if at >= 0.0:
		var x := FIRST + (at + 0.5) * step_wide()
		draw_line(Vector2(x, TOP - 1.5 * GAP), Vector2(x, TOP + 5.6 * GAP), Color(RED, 0.7), 3.0, true)
	for note: Array in notes:
		var sounding := at >= 0.0 and at >= float(note[0]) and at < float(note[0]) + float(note[2])
		var x := FIRST + (float(note[0]) + 0.5) * step_wide()
		var y := LullDeskMusic.height_of(int(note[1]), TOP, GAP)
		if int(note[2]) > 1: # How long it is held.
			draw_line(Vector2(x + 18.0, y), Vector2(x + (float(note[2]) - 0.75) * step_wide(), y), Color(INK, 0.16), 9.0)
		LullDeskMusic.draw_note(self, x, int(note[1]), int(note[2]), TOP, GAP, RED if sounding else INK)
	if _hover.x >= 0 and not playing:
		LullDeskMusic.draw_note(self, FIRST + (_hover.x + 0.5) * step_wide(), _hover.y, length, TOP, GAP, Color(0.75, 0.35, 0.25, 0.45))
		_write(LullDeskMusic.NAMES[LullDeskMusic.note_at(_hover.y, key) % 12], "typed", 24, Vector2(LEFT - 52.0, LullDeskMusic.height_of(_hover.y, TOP, GAP) + 8.0), RED)
	if notes.is_empty() and _hover.x < 0:
		_write("Four bars. Put notes in them.", "hand", 54, Vector2(560, TOP + 2.6 * GAP), Color(INK, 0.35))
	_draw_horns()
	for button: Array in BUTTONS:
		_draw_button(button)


func _draw_title() -> void:
	draw_line(Vector2(TITLE.position.x, TITLE.end.y - 8.0), Vector2(TITLE.end.x, TITLE.end.y - 8.0), RED if typing else LINES, 2.0, true)
	var text := title + ("|" if typing else "")
	var ink := INK
	if text.is_empty():
		text = "Write its name here"
		ink = Color(INK, 0.35)
	var face := Lettering.font("hand")
	var points := 76
	while points > 30 and face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > TITLE.size.x:
		points -= 4
	draw_string(face, Vector2(TITLE.position.x, TITLE.end.y - 22.0), text, HORIZONTAL_ALIGNMENT_CENTER, TITLE.size.x, points, ink)
	_write("Riff for\n“Nobody in Particular”", "typed", 19, Vector2(70, 62), LINES)
	if sent:
		draw_set_transform(Vector2(1196, 84), -0.09)
		draw_rect(Rect2(0, -36, 168, 50), RED, false, 4.0)
		_write("ON THE STAND", "bold", 23, Vector2(9, -2), RED)
		draw_set_transform(Vector2.ZERO)


func _draw_horns() -> void:
	const SMALL := 9.0
	for i: int in PARTS.size():
		var top := HORNS + i * ROW
		LullDeskMusic.draw_staff(self, LEFT + 130.0, RIGHT, top, SMALL, key, Color(LINES, 0.75), 4, FIRST - 14.0)
		_write(String(PARTS[i]).capitalize(), "hand", 40, Vector2(LEFT - 26.0, top + 30.0), Color(INK, 0.9 if copied else 0.4))
		if not copied:
			continue
		for note: Array in notes:
			var sounds := LullDeskMusic.horns(LullDeskMusic.note_at(int(note[1]), key), key, harmony)
			var shown := LullDeskMusic.place_of(sounds[PARTS[i]], key)
			LullDeskMusic.draw_note(self, FIRST + (float(note[0]) + 0.5) * step_wide(), shown, int(note[2]), top, SMALL, Color("26346e"))


func _draw_button(button: Array) -> void:
	var id: StringName = button[0]
	var place := Rect2(float(button[2]), BUTTON_TOP, float(button[3]), BUTTON_TALL)
	var chosen := (id == &"length_1" and length == 1) or (id == &"length_2" and length == 2) or (id == &"length_4" and length == 4) \
			or (id == &"unison" and copied and not harmony) or (id == &"harmony" and copied and harmony) or (id == &"hear" and playing)
	var paper := Color("d9694f") if id == &"send" else (Color("f8f2e0") if not chosen else Color("2b3a63"))
	if id == _over:
		paper = paper.lightened(0.12) if chosen or id == &"send" else Color("f6dfc4")
	draw_rect(Rect2(place.position + Vector2(3, 4), place.size), Color(0.2, 0.12, 0.05, 0.28))
	draw_rect(place, paper)
	draw_rect(place.grow(-4.0), Color(LINES, 0.7) if id != &"send" else Color("f6dfc4"), false, 1.5)
	var ink := Color("f8f2e0") if chosen or id == &"send" else INK
	if String(id).begins_with("length"):
		LullDeskMusic.draw_note(self, place.get_center().x - 3.0, 3, String(id).right(1).to_int(), place.position.y - 7.0, 13.0, ink)
		return
	var words := String(button[1])
	if id == &"hear" and playing:
		words = "Stop"
	draw_string(Lettering.font("typed"), Vector2(place.position.x, place.get_center().y + 7.0), words, HORIZONTAL_ALIGNMENT_CENTER, place.size.x, 19, ink)


func _write(text: String, font: String, points: int, where: Vector2, ink: Color) -> void:
	draw_multiline_string(Lettering.font(font), where, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, -1, ink)
