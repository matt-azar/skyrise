class_name RomeForumVerse
extends CanvasLayer
## What the orator is saying, lit word by word, and under it the crowd: a line that
## shakes with their noise and lies flat when they are quiet.

const PALE := Color("e9dfc6")
const DIM := Color(0.91, 0.87, 0.77, 0.55)
const CRIMSON := Color("ff5a4a")
const GOLD := Color("f2c46a")
const SIZE := 40

var words: PackedStringArray = []
var starts: Array = []
## The word to lean on, or -1.
var lean := -1
var at := 0.0
var noise := 0.0
var heat := 0.0
## What the last thing came to, such as "Hushed."
var note := ""

var _page: Control
var _note_left := 0.0
var _ring := -1.0
var _clock := 0.0


func _init() -> void:
	layer = 2
	_page = Control.new()
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.draw.connect(_draw_page)
	add_child(_page)


func show_line(text: String, times: Array, lean_on: int) -> void:
	words = text.replace("\n", " \n").split(" ", false)
	starts = times
	lean = lean_on
	at = 0.0


func clear() -> void:
	words = []
	lean = -1


func tell(text: String) -> void:
	note = text
	_note_left = 1.8


func _process(delta: float) -> void:
	_clock += delta
	_note_left = maxf(_note_left - delta, 0.0)
	_page.queue_redraw()


func _draw_page() -> void:
	var area := _page.size
	var middle := area.x / 2.0
	_draw_noise(Vector2(middle, area.y * 0.875))
	var font := Lettering.font("serif_bold")
	if _note_left > 0.0:
		var width := font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x
		_words(font, Vector2(middle - width / 2.0, area.y * 0.848), note, 26, Color(GOLD, minf(_note_left * 2.0, 1.0)))
	if words.is_empty():
		return
	var lines: Array[PackedInt32Array] = [PackedInt32Array()]
	var index := 0
	for word: String in words:
		if word.begins_with("\n"):
			lines.append(PackedInt32Array())
		lines[-1].append(index)
		index += 1
	var space := font.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
	var y := area.y * 0.79 - (lines.size() - 1) * SIZE * 1.25
	for line: PackedInt32Array in lines:
		var width := -space
		for i: int in line:
			width += font.get_string_size(words[i].strip_edges(), HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x + space
		var x := middle - width / 2.0
		for i: int in line:
			var word := words[i].strip_edges()
			var wide := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE).x
			var said := at >= float(starts[i]) if i < starts.size() else true
			var color := PALE if said else DIM
			if i == lean:
				color = CRIMSON if said else Color(CRIMSON, 0.75)
				_page.draw_line(Vector2(x, y + 9), Vector2(x + wide, y + 9), color, 2.5, true)
				_draw_ring(Vector2(x + wide / 2.0, y - SIZE * 0.3), wide, float(starts[i]) + 0.18 - at)
			_words(font, Vector2(x, y), word, SIZE, color)
			x += wide + space
		y += SIZE * 1.25


## Closes on the word as it is about to be spoken.
func _draw_ring(center: Vector2, wide: float, left: float) -> void:
	if left > 1.1 or left < -0.3:
		return
	var out := maxf(left, 0.0) * 90.0
	var box := Rect2(center - Vector2(wide / 2.0 + 14 + out, SIZE * 0.72 + out), Vector2(wide + 28 + 2 * out, SIZE * 1.44 + 2 * out))
	_page.draw_rect(box, Color(CRIMSON, clampf(1.1 - left, 0.0, 1.0) * (1.0 if left > 0.0 else 1.0 + left * 3.0)), false, 2.0, true)


func _draw_noise(center: Vector2) -> void:
	var points := PackedVector2Array()
	for i: int in 97:
		var t := i / 96.0
		var swell := sin(t * PI)
		var x := t * 40.0
		var shake := sin(x * 1.3 + _clock * 9.0) * sin(x * 0.37 - _clock * 4.1) + 0.5 * sin(x * 3.1 - _clock * 17.0)
		points.append(center + Vector2((t - 0.5) * 520.0, shake * swell * (noise * 30.0 + 0.6)))
	var color := PALE.lerp(CRIMSON, heat)
	_page.draw_polyline(points, Color(0, 0, 0, 0.6), 5.0, true)
	_page.draw_polyline(points, color if noise > 0.24 else GOLD, 2.0, true)


func _words(font: Font, where: Vector2, text: String, size: int, color: Color) -> void:
	_page.draw_string_outline(font, where, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 9, Color(0, 0, 0, 0.8 * color.a))
	_page.draw_string(font, where, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
