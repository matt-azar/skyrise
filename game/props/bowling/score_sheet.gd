class_name BowlingSheet
extends Control
## A printed score sheet that somebody fills in by hand, in pencil.

signal wrote
signal finished

const SIZE := Vector2(1600, 520)
const LEFT := 24.0
const FRAMES := 204.0
const HEAD := 84.0
const ROW := 170.0
const PAPER := Color("f4e8cb")
const INK := Color("1d5d60")
const ACCENT := Color("c9561f")
const LEAD := Color(0.17, 0.16, 0.17, 0.86)

## Leaves worth practicing: the name, and the pins left up.
const LEAVES: Array[Array] = [
	["Ten pin", [10]],
	["Bucket", [2, 4, 5, 8]],
	["Baby split", [3, 10]],
	["Dime store", [5, 10]],
	["Washout", [1, 2, 10]],
	["Big four", [4, 6, 7, 10]],
	["Greek church", [4, 6, 7, 9, 10]],
	["Seven ten", [7, 10]],
]

## Kept, because drawn words turn to blocks once nothing holds their typeface.
static var _bold := Lettering.font("bold")
static var _print := Lettering.font("sign")
static var _pencil := Lettering.font("hand")

var lane_number := 1

var _state := {}
var _marks: Dictionary[String, Mark] = {}
var _waiting: Array[Mark] = []


func _init() -> void:
	size = SIZE
	custom_minimum_size = SIZE
	mouse_filter = MOUSE_FILTER_IGNORE
	var title := Label.new()
	title.text = "The Eleventh Frame"
	title.position = Vector2(112, -4)
	Lettering.apply(title, "script", 50, INK)
	add_child(title)


func is_writing() -> bool:
	return not _waiting.is_empty()


## Shows a state of play. New marks are written one after another if `slowly`.
##   {"mode": "game", "players": [{"name", "rolls"}], "eleven": bool, "note": "", "best": ""}
##   {"mode": "practice", "done": [0, 3], "now": 2}
func show_state(state: Dictionary, slowly: bool) -> void:
	_state = state.duplicate(true)
	var wanted: Dictionary[String, Mark] = {}
	if state.mode == "practice":
		_practice_marks(wanted)
	else:
		_game_marks(wanted)
	for key: String in _marks.keys():
		if not wanted.has(key) or wanted[key].words != _marks[key].words or wanted[key].rect != _marks[key].rect:
			_waiting.erase(_marks[key])
			_marks[key].queue_free()
			_marks.erase(key)
	for key: String in wanted:
		if _marks.has(key):
			wanted[key].free()
			continue
		_marks[key] = wanted[key]
		add_child(wanted[key])
		wanted[key].set_shown(0.0 if slowly else 1.0)
		if slowly:
			_waiting.append(wanted[key])
	if not slowly:
		for mark: Mark in _waiting:
			mark.set_shown(1.0)
		_waiting.clear()
	set_process(is_writing())
	queue_redraw()


func _process(delta: float) -> void:
	if _waiting.is_empty():
		set_process(false)
		finished.emit()
		return
	var mark := _waiting[0]
	if mark.shown <= 0.0:
		wrote.emit()
	mark.set_shown(mark.shown + delta / mark.seconds)
	if mark.shown >= 1.25: # The hand lifts before the next mark.
		_waiting.pop_front()


func _eleven() -> bool:
	return _state.get("eleven", false)


## Where a frame's column begins and how wide it is. 10 is the extra box and
## 11 the total.
func _column(frame: int) -> Vector2:
	var wide := 100.0 if _eleven() else 112.0
	var tenth := 138.0 if _eleven() else 150.0
	var extra := 190.0 if _eleven() else 0.0
	if frame < 9:
		return Vector2(FRAMES + frame * wide, wide)
	if frame == 9:
		return Vector2(FRAMES + 9 * wide, tenth)
	if frame == 10:
		return Vector2(FRAMES + 9 * wide + tenth, extra)
	var from := FRAMES + 9 * wide + tenth + extra
	return Vector2(from, SIZE.x - LEFT - from)


func _game_marks(wanted: Dictionary[String, Mark]) -> void:
	var players: Array = _state.players
	for row: int in players.size():
		var rolls := BowlingScore.whole(players[row].rolls)
		var top := HEAD + 32.0 + row * ROW
		var id := "%d " % row
		wanted[id + "name"] = Mark.new(players[row].name, Rect2(LEFT + 6, top + 50, 170, 90), 62, row * 7)
		var frames := BowlingScore.frames(rolls)
		var totals := BowlingScore.totals(rolls)
		for frame: int in frames.size():
			var column := _column(frame)
			var marks := BowlingScore.marks(frames[frame])
			var cell := column.y / (3.0 if frame == 9 else 2.0)
			for i: int in marks.size():
				var place := 1 if frame < 9 and marks[i] == BowlingScore.STRIKE else i
				wanted["%sball %d %d" % [id, frame, i]] = Mark.new(marks[i], Rect2(column.x + place * cell, top, cell, 56), 48, row * 31 + frame * 3 + i)
			if frame < totals.size():
				wanted["%stotal %d" % [id, frame]] = Mark.new(str(totals[frame]), Rect2(column.x, top + 60, column.y, 104), 74, row * 17 + frame)
		if BowlingScore.is_over(rolls):
			var column := _column(11)
			wanted[id + "sum"] = Mark.new(str(totals[9]), Rect2(column.x, top + 26, column.y, 124), 92 if not _eleven() else 80, 5 + row)
	if not String(_state.get("note", "")).is_empty():
		var column := _column(10)
		wanted["note"] = Mark.new(_state.note, Rect2(column.x + 4, HEAD + 36, column.y - 8, ROW - 8), 42, 3)
		wanted["note"].seconds = 2.2
	if not String(_state.get("best", "")).is_empty():
		wanted["best"] = Mark.new(_state.best, Rect2(1010, 458, 560, 58), 46, 9)


func _practice_marks(wanted: Dictionary[String, Mark]) -> void:
	for i: int in _state.done:
		wanted["done %d" % i] = Mark.new("tick", _leaf_cell(i).grow_individual(-250, -30, -10, -40), 0, i)
	if _state.get("now", -1) >= 0:
		wanted["now"] = Mark.new("ring", _leaf_cell(_state.now).grow(-8), 0, int(_state.now))


func _leaf_cell(i: int) -> Rect2:
	var wide := (SIZE.x - 2 * LEFT) / 4.0
	return Rect2(LEFT + (i % 4) * wide, HEAD + 12 + (i / 4) * 196, wide, 190)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), PAPER)
	if _state.is_empty():
		return
	draw_circle(Vector2(60, 46), 32, ACCENT, true, -1.0, true)
	draw_string(_bold, Vector2(28, 62), str(lane_number), HORIZONTAL_ALIGNMENT_CENTER, 64, 46, PAPER)
	if _state.mode == "practice":
		draw_string(_print, Vector2(1000, 58), "SPARE PRACTICE", HORIZONTAL_ALIGNMENT_RIGHT, 570, 34, INK)
		_draw_leaves()
		return
	draw_string(_print, Vector2(1000, 58), "TUESDAY NIGHT MIXED", HORIZONTAL_ALIGNMENT_RIGHT, 570, 30, INK)
	var bottom := HEAD + 32 + 2 * ROW
	draw_rect(Rect2(LEFT, HEAD, SIZE.x - 2 * LEFT, 32), INK)
	draw_string(_print, Vector2(LEFT + 12, HEAD + 24), "NAME", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PAPER)
	for frame: int in 12:
		var column := _column(frame)
		if column.y <= 0.0:
			continue
		draw_line(Vector2(column.x, HEAD), Vector2(column.x, bottom), INK, 3.0)
		if frame != 10: # Nothing is printed over the extra one.
			draw_string(_print, Vector2(column.x, HEAD + 25), str(frame + 1) if frame < 10 else "TOTAL", HORIZONTAL_ALIGNMENT_CENTER, column.y, 22, PAPER)
		if frame < 10:
			for row: int in 2:
				var top := HEAD + 32 + row * ROW
				var cells := 3 if frame == 9 else 2
				for i: int in range(1, cells):
					var x := column.x + column.y / cells * i
					draw_line(Vector2(x, top), Vector2(x, top + 56), INK, 2.0)
				var from := column.x if frame == 9 else column.x + column.y / 2.0
				draw_line(Vector2(from, top + 56), Vector2(column.x + column.y, top + 56), INK, 2.0)
	draw_rect(Rect2(LEFT, HEAD, SIZE.x - 2 * LEFT, bottom - HEAD), INK, false, 4.0)
	draw_line(Vector2(LEFT, HEAD + 32 + ROW), Vector2(SIZE.x - LEFT, HEAD + 32 + ROW), INK, 3.0)
	draw_string(_print, Vector2(LEFT + 4, 500), "PLEASE STAY BEHIND THE LINE", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK)
	for i: int in 3:
		draw_circle(Vector2(420 + i * 22, 492), 6, ACCENT if i != 1 else INK, true, -1.0, true)


func _draw_leaves() -> void:
	for i: int in LEAVES.size():
		var cell := _leaf_cell(i)
		draw_rect(cell.grow(-4), INK, false, 2.5)
		draw_string(_print, cell.position + Vector2(18, 172), LEAVES[i][0], HORIZONTAL_ALIGNMENT_LEFT, 330, 26, INK)
		draw_string(_print, cell.position + Vector2(18, 42), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, 60, 30, ACCENT)
		for pin: int in range(1, 11):
			var spot := BowlingPlay.spot(pin)
			var at := cell.position + Vector2(160 + spot.x * 128, 132 + (spot.z - BowlingPlay.HEAD_PIN) * 128)
			if pin in LEAVES[i][1]:
				draw_circle(at, 12, ACCENT, true, -1.0, true)
			else:
				draw_circle(at, 5, Color(INK, 0.45), true, -1.0, true)


## One thing written in pencil. It is uncovered from left to right.
class Mark extends Control:
	var words: String
	var rect: Rect2
	var shown := 0.0
	var seconds := 0.3

	var _strokes: Array[PackedVector2Array] = []
	var _lines := PackedStringArray()
	var _font_size: int
	var _tilt := Transform2D.IDENTITY

	func _init(text: String, place: Rect2, font_size: int, luck: int) -> void:
		words = text
		rect = place
		_font_size = font_size
		position = place.position
		size = place.size
		clip_contents = true
		mouse_filter = MOUSE_FILTER_IGNORE
		var dice := RandomNumberGenerator.new()
		dice.seed = hash("%s %d" % [text, luck])
		var wobble := Vector2(dice.randf_range(-3, 3), dice.randf_range(-3, 3))
		_tilt = Transform2D(dice.randf_range(-0.05, 0.05), size / 2.0 + wobble) * Transform2D(0, -size / 2.0)
		var w := size.x
		var h := size.y
		match text:
			BowlingScore.STRIKE:
				_stroke(Vector2(w * 0.2, h * 0.16), Vector2(w * 0.78, h * 0.82), 4, dice)
				_stroke(Vector2(w * 0.8, h * 0.14), Vector2(w * 0.22, h * 0.86), -4, dice)
			BowlingScore.SPARE:
				_stroke(Vector2(w * 0.8, h * 0.12), Vector2(w * 0.2, h * 0.88), 3, dice)
			BowlingScore.MISS:
				_stroke(Vector2(w * 0.28, h * 0.52), Vector2(w * 0.74, h * 0.47), 2, dice)
			"tick":
				_stroke(Vector2(w * 0.12, h * 0.55), Vector2(w * 0.38, h * 0.9), 3, dice)
				_stroke(Vector2(w * 0.38, h * 0.9), Vector2(w * 0.95, h * 0.08), -8, dice)
			"ring":
				var ring := PackedVector2Array()
				for i: int in 49:
					var angle := -2.2 + (TAU + 0.35) * i / 48.0
					var far := 0.47 + 0.02 * sin(angle * 2.0 + luck) + 0.012 * i / 48.0
					ring.append(Vector2(w, h) / 2.0 + Vector2(cos(angle) * w, sin(angle) * h) * far * Vector2(1.0, 0.98))
				_strokes.append(ring)
				seconds = 0.6
			_:
				_lines = text.split("\n")
				seconds = 0.18 + 0.05 * text.length()

	func set_shown(amount: float) -> void:
		shown = amount
		queue_redraw()

	func _stroke(a: Vector2, b: Vector2, bend: float, dice: RandomNumberGenerator) -> void:
		var line := PackedVector2Array()
		var side := (b - a).orthogonal().normalized()
		var lean := bend + dice.randf_range(-2, 2)
		for i: int in 9:
			var t := i / 8.0
			line.append(a.lerp(b, t) + side * sin(t * PI) * lean)
		_strokes.append(line)

	func _draw() -> void:
		if shown <= 0.0:
			return
		draw_set_transform_matrix(_tilt)
		if _lines.is_empty():
			var left := clampf(shown, 0.0, 1.0) * _strokes.size()
			for stroke: PackedVector2Array in _strokes:
				var many := ceili(clampf(left, 0.0, 1.0) * (stroke.size() - 1)) + 1
				if many > 1:
					draw_polyline(stroke.slice(0, many), LEAD, 5.0, true)
					draw_polyline(stroke.slice(0, many), Color(LEAD, 0.3), 8.0, true)
				left -= 1.0
			return
		var font := BowlingSheet._pencil
		var font_size := _font_size
		var tall := font_size * 1.0 * _lines.size()
		var most := 0
		for line: String in _lines:
			most += line.length()
		# Letters come one at a time, as they would from a hand.
		var letters := ceili(clampf(shown, 0.0, 1.0) * most)
		for i: int in _lines.size():
			var wide := font.get_string_size(_lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			var fit := mini(font_size, int(font_size * (size.x - 6) / maxf(wide, 1.0)))
			wide *= float(fit) / font_size
			var at := Vector2((size.x - wide) / 2.0, (size.y - tall) / 2.0 + font_size * (i + 0.78))
			var part := _lines[i].left(maxi(letters, 0))
			draw_string(font, at, part, HORIZONTAL_ALIGNMENT_LEFT, -1, fit, LEAD)
			letters -= _lines[i].length()
