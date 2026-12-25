class_name RomeBrutusLettersSheet
extends Control
## The comparing of hands. The player takes a habit from the letter Cassius signed, such
## as the tail of his d, and lays it over the same letter in the others. Two habits in a
## paper prove it is his, though he thought to change some. One paper is honest: it has
## to be cleared of all four.
##
## The pictures and the place of each letter come from tools/rome/brutus_letters.py.

signal sounded(id: String, volume_db: float, pitch: float)
signal judged(name: String)
signal solved

const DOTS := Vector2(1280, 800)
const PICTURES := "res://art/pictures/rome_brutus/%s.webp"
const FACTS := "res://data/julius_caesar/brutus_letters.json"
const THROWN: Array[String] = ["awake", "name", "once", "age", "gutter"]
const HABITS := "dtk&"
const ENOUGH := 2 # Habits that prove a paper is his.
const HIS := Rect2(24, 56, 600, 428.6)
const THEIRS := Rect2(656, 56, 600, 428.6)
const REACH := 96.0 # The glass.
const ZOOM := 2.3
const INK := Color("2a1f18")
const CREAM := Color("e9dcc0")
const RED := Color("a02c22")
const FOUND: Dictionary[String, String] = {
	"d": "His d. The tail curls back over the bowl.",
	"t": "His t. The bar does not touch the stem.",
	"k": "His k. The leg goes below the line.",
	"&": "His &. It looks like a 3 turned backward, with a bar.",
}

## Which habits have been taken from his letter.
var traced := ""
## What has been compared: {"awake": {"d": false, "k": true}}.
var results: Dictionary = {}
var shown := 0
var holding := ""
var in_use := false
var is_solved := false
var message := "Move the glass over the letter he signed. Look for a letter that he forms in an unusual way."

var _letters: Dictionary = {}
var _pages: Dictionary[String, Texture2D] = {}
var _mouse := Vector2(330, 300)
var _wood: Texture2D
## The two letters last laid side by side: [his box, page, its box, alike].
var _pair: Array = []


func _init() -> void:
	size = DOTS
	custom_minimum_size = DOTS
	_letters = Building.read_json(FACTS).letters
	for id: String in ["cassius"] + THROWN:
		_pages[id] = load(PICTURES % id) as Texture2D
	_wood = load("res://art/textures/pier_boards/color.jpg") as Texture2D
	texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED


func turn(step: int) -> void:
	shown = posmod(shown + step, THROWN.size())
	_pair = []
	sounded.emit("page", -10.0, randf_range(0.95, 1.05))
	message = "Lay one of his habits over the same letter here." if not is_judged(THROWN[shown]) else _verdict(THROWN[shown])
	queue_redraw()


## Takes up a habit already traced, counting from 0.
func hold(at: int) -> void:
	if at < HABITS.length() and traced.contains(HABITS[at]):
		holding = HABITS[at]
		message = FOUND[holding]
		sounded.emit("rustle", -16.0, 1.3)
		queue_redraw()


func is_judged(id: String) -> bool:
	return is_his(id) or is_clear(id)


## Proved to be Cassius' writing.
func is_his(id: String) -> bool:
	return ((results.get(id, {}) as Dictionary).values().count(true)) >= ENOUGH


## Has none of his habits.
func is_clear(id: String) -> bool:
	var tried: Dictionary = results.get(id, {})
	return tried.size() == HABITS.length() and not tried.values().has(true)


func capture() -> Dictionary:
	return {"traced": traced, "results": results, "solved": is_solved, "shown": shown}


func restore(state: Dictionary) -> void:
	traced = String(state.get("traced", ""))
	results = (state.get("results", {}) as Dictionary).duplicate(true)
	is_solved = bool(state.get("solved", false))
	shown = clampi(int(state.get("shown", 0)), 0, THROWN.size() - 1)
	holding = ""
	queue_redraw()


## Where a letter of the alphabet stands on the desk, for tests.
func find(id: String, letter: String) -> Vector2:
	for mark: Array in _letters[id].marks:
		if mark[0] == letter:
			return _on_desk(HIS if id == "cassius" else THEIRS, mark[1]).get_center()
	return Vector2.ZERO


func click(at: Vector2) -> void:
	if HIS.has_point(at):
		_take(_mark_at("cassius", HIS, at))
	elif THEIRS.has_point(at):
		_compare(THROWN[shown], _mark_at(THROWN[shown], THEIRS, at))
	else:
		for i: int in HABITS.length():
			if _slip(i).has_point(at):
				hold(i)
		for i: int in THROWN.size():
			if _tab(i).has_point(at):
				turn(i - shown)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = (event as InputEventMouse).position
		queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		click(_mouse)


func _take(mark: Array) -> void:
	if mark.is_empty():
		return
	var letter: String = mark[0]
	if not mark[2]:
		message = "%s Anybody might write it that way." % _a(letter)
		return
	holding = letter
	_pair = []
	message = FOUND[letter]
	if not traced.contains(letter):
		traced += letter
		message += " Traced."
		sounded.emit("pen_scratch", -8.0, 1.0)
	else:
		sounded.emit("rustle", -16.0, 1.3)


func _compare(id: String, mark: Array) -> void:
	if mark.is_empty():
		return
	var letter: String = mark[0]
	if holding.is_empty():
		message = "First find a habit in the letter he signed, on the left."
		return
	if letter != holding:
		message = "%s You are holding his %s." % [_a(letter), holding]
		return
	var was_judged := is_judged(id)
	var alike: bool = mark[2]
	(results.get_or_add(id, {}) as Dictionary)[letter] = alike
	_pair = [_his(letter), id, mark[1], alike]
	sounded.emit("clink" if alike else "rustle", -12.0, 1.4 if alike else 0.9)
	if was_judged:
		message = _verdict(id)
	elif is_judged(id):
		message = _verdict(id)
		sounded.emit("rubber_stamp", -8.0, 0.8)
		judged.emit(id)
	elif alike:
		message = "This %s is the same. Find one more that matches." % letter
	else:
		message = "This is not how he writes %s. Try another letter." % letter
	if not is_solved and THROWN.all(is_judged):
		is_solved = true
		message = "All four of these letters are in Cassius’s hand. The one about the gutter is not."
		solved.emit()


func _verdict(id: String) -> String:
	return "Cassius wrote this one too." if is_his(id) else "Cassius did not write this one. It is about a gutter."


func _a(letter: String) -> String:
	const NAMES: Dictionary[String, String] = {",": "A comma.", ".": "A full stop.", "!": "An exclamation mark.", "?": "A question mark.", ":": "A colon.", "'": "An apostrophe."}
	if NAMES.has(letter):
		return NAMES[letter]
	return ("An %s." if "aefhilmnorsxAEFHILMNORSX".contains(letter) else "A %s.") % letter


func _his(letter: String) -> Array:
	for mark: Array in _letters["cassius"].marks:
		if mark[0] == letter:
			return mark[1]
	return []


func _on_desk(page: Rect2, box: Array) -> Rect2:
	var small := page.size.x / 896.0
	return Rect2(page.position + Vector2(box[0], box[1]) * small, Vector2(box[2], box[3]) * small)


## The mark under a point, or [].
func _mark_at(id: String, page: Rect2, at: Vector2) -> Array:
	var best: Array = []
	var near := 26.0
	for mark: Array in _letters[id].marks:
		var box := _on_desk(page, mark[1])
		if box.grow(3).has_point(at) and box.get_center().distance_to(at) < near:
			near = box.get_center().distance_to(at)
			best = mark
	return best


func _slip(i: int) -> Rect2:
	return Rect2(28 + i * 100, 556, 88, 124)


func _tab(i: int) -> Rect2:
	return Rect2(800 + i * 92, 560, 84, 60)


func _draw() -> void:
	draw_texture_rect(_wood, Rect2(0, 0, 1280, 1280), false, Color(1.0, 0.72, 0.5))
	draw_rect(Rect2(Vector2.ZERO, DOTS), Color("2a180d"), false, 18.0)
	_words("He signed this one", Vector2(HIS.position.x + 6, 44), 27, CREAM)
	_words("Thrown in at the window:  %d of %d" % [shown + 1, THROWN.size()], Vector2(THEIRS.position.x + 6, 44), 27, CREAM)
	_paper("cassius", HIS)
	_paper(THROWN[shown], THEIRS)
	_marks()
	_slips()
	_tabs()
	_side_by_side()
	draw_rect(Rect2(20, 722, 1240, 56), Color(0.08, 0.04, 0.02, 0.6))
	draw_string(Lettering.font("serif"), Vector2(40, 761), message, HORIZONTAL_ALIGNMENT_CENTER, 1200, 32, CREAM)
	if in_use and _mouse.y < 520.0:
		_glass()


func _paper(id: String, at: Rect2) -> void:
	draw_rect(Rect2(at.position + Vector2(7, 9), at.size).grow(-3), Color(0, 0, 0, 0.35))
	draw_texture_rect(_pages[id], at, false)
	if id != "cassius" and is_judged(id):
		_seal(at.end - Vector2(76, 70), 42.0, is_his(id))


func _seal(at: Vector2, radius: float, his: bool) -> void:
	var wax := RED if his else Color("4d6a3c")
	draw_circle(at + Vector2(2, 3), radius, Color(0, 0, 0, 0.35))
	var rim := PackedVector2Array()
	for i: int in 36:
		rim.append(at + Vector2.from_angle(TAU * i / 36.0) * radius * (1.0 + 0.07 * sin(i * 2.1) + 0.04 * sin(i * 5.3)))
	draw_colored_polygon(rim, wax)
	draw_arc(at, radius * 0.72, 0, TAU, 32, wax.darkened(0.35), radius * 0.07, true)
	var points := roundi(radius * 1.05)
	draw_string(Lettering.font("serif_bold"), at + Vector2(-radius, points * 0.36), "C" if his else "I", HORIZONTAL_ALIGNMENT_CENTER, radius * 2, points, wax.darkened(0.45))


## Rings round what has been taken and compared.
func _marks() -> void:
	for mark: Array in _letters["cassius"].marks:
		if mark[2] and mark[0] == holding:
			var box := _on_desk(HIS, mark[1])
			draw_arc(box.get_center(), box.size.length() * 0.42, 0, TAU, 28, Color(RED, 0.4), 1.5, true)
	var tried: Dictionary = results.get(THROWN[shown], {})
	for mark: Array in _letters[THROWN[shown]].marks:
		if tried.has(mark[0]):
			var box := _on_desk(THEIRS, mark[1])
			draw_arc(box.get_center(), box.size.length() * 0.45, 0, TAU, 28, Color(RED, 0.75) if tried[mark[0]] else Color(0.25, 0.3, 0.4, 0.5), 2.0, true)


func _slips() -> void:
	_words("His habits", Vector2(30, 540), 25, CREAM)
	for i: int in HABITS.length():
		var at := _slip(i)
		var letter := HABITS[i]
		if not traced.contains(letter):
			draw_rect(at, Color(CREAM, 0.4), false, 2.0)
			draw_string(Lettering.font("serif"), at.position + Vector2(0, 78), "?", HORIZONTAL_ALIGNMENT_CENTER, at.size.x, 44, Color(CREAM, 0.5))
			continue
		if holding == letter:
			at.position.y -= 12
			draw_rect(at.grow(4), Color("d8a24a"))
		draw_rect(at, Color("e8dfc6"))
		_glyph("cassius", _his(letter), at.grow(-10).grow_side(SIDE_BOTTOM, -12))
		draw_string(Lettering.font("serif"), at.position + Vector2(0, 117), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, at.size.x, 20, Color(INK, 0.7))


func _tabs() -> void:
	_words("The papers", Vector2(800, 540), 25, CREAM)
	for i: int in THROWN.size():
		var at := _tab(i)
		if i == shown:
			draw_rect(at.grow(4), Color("d8a24a"))
		draw_texture_rect(_pages[THROWN[i]], at, false, Color.WHITE if i == shown else Color(0.75, 0.72, 0.68))
		if is_judged(THROWN[i]):
			_seal(at.end - Vector2(14, 8), 17.0, is_his(THROWN[i]))
		var tried: Dictionary = results.get(THROWN[i], {})
		for k: int in HABITS.length():
			if tried.has(HABITS[k]):
				draw_string(Lettering.font("serif_bold"), at.position + Vector2(k * 21, 88), HABITS[k], HORIZONTAL_ALIGNMENT_CENTER, 21, 22, Color("e07a5c") if tried[HABITS[k]] else Color(CREAM, 0.4))


## The two letters large, his and theirs.
func _side_by_side() -> void:
	var left := Rect2(456, 540, 130, 150)
	var right := Rect2(640, 540, 130, 150)
	if _pair.is_empty():
		return
	for at: Rect2 in [left, right]:
		draw_rect(at, Color("e8dfc6"))
	_glyph("cassius", _pair[0], left.grow(-10))
	_glyph(_pair[1], _pair[2], right.grow(-10))
	draw_string(Lettering.font("serif_bold"), Vector2(586, 634), "=" if _pair[3] else "≠", HORIZONTAL_ALIGNMENT_CENTER, 54, 52, Color("e07a5c") if _pair[3] else CREAM)


## One letter of a page, as large as fits in `at`.
func _glyph(id: String, box: Array, at: Rect2) -> void:
	var from := Rect2(box[0], box[1], box[2], box[3]).grow(3)
	var big := minf(at.size.x / from.size.x, at.size.y / from.size.y)
	draw_texture_rect_region(_pages[id], Rect2(at.get_center() - from.size * big / 2.0, from.size * big), from)


## The glass, and all that is under it, larger.
func _glass() -> void:
	var round_ := PackedVector2Array()
	for i: int in 48:
		round_.append(_mouse + Vector2.from_angle(TAU * i / 48.0) * REACH)
	draw_circle(_mouse + Vector2(8, 12), REACH + 6, Color(0, 0, 0, 0.3))
	draw_colored_polygon(round_, Color("5a3d28"))
	for one: Array in [["cassius", HIS], [THROWN[shown], THEIRS]]:
		var page: Rect2 = one[1]
		if not page.grow(REACH / ZOOM).has_point(_mouse):
			continue
		var uvs := PackedVector2Array()
		for point: Vector2 in round_:
			uvs.append((_mouse + (point - _mouse) / ZOOM - page.position) / page.size)
		draw_colored_polygon(round_, Color.WHITE, uvs, _pages[one[0]])
	draw_arc(_mouse, REACH * 0.86, PI * 1.05, PI * 1.45, 20, Color(1, 1, 1, 0.16), 9.0, true)
	draw_arc(_mouse, REACH + 3, 0, TAU, 64, Color("5e431f"), 11.0, true)
	draw_arc(_mouse, REACH + 4, 0, TAU, 64, Color("c39a55"), 5.0, true)
	var way := Vector2.from_angle(0.95)
	draw_line(_mouse + way * (REACH + 8), _mouse + way * (REACH + 84), Color("3a2415"), 17.0)
	draw_line(_mouse + way * (REACH + 6), _mouse + way * (REACH + 22), Color("c39a55"), 19.0)


func _words(text: String, at: Vector2, points: int, color: Color) -> void:
	draw_string(Lettering.font("serif"), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, color)
