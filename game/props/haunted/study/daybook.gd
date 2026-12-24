class_name HauntedStudyDaybook
extends HauntedProp
## The book on the big desk that writes about the player. It keeps a line for
## each room they enter and some of what they do, and a pen that nobody holds
## adds to it. The words are in data/haunted_study.json.
##
## Its lines are kept in the house's memory, under "study_log".

const MOST := 28
const ON_A_PAGE := 5
const LOG := "study_log"
const SEEN := "study_seen"
const NIB := Vector3(0.115, 0.012, 0.02)
const INKWELL := Vector3(0.3, 0.02, -0.1)

var book: Book

var _pen: Node3D
var _scratch := 0.0
var _place := ""
var _poll := 0.0
var _idle := 9.0
var _counts: Dictionary[String, int] = {}
var _quiet := 0


func _ready() -> void:
	book = Book.new()
	book.name = "Book"
	book.text = "haunted_study/daybook"
	book.cloth = "#2c1a14"
	book.lies_open = true
	book.keeper = self
	add_child(book)
	_build_pen()
	Facts.event.connect(_on_event)
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var house := HauntedHouse.of(self)
	if house == null:
		return
	house.news.connect(_on_news)
	house.restored.connect(func() -> void: book.refresh())
	book.refresh()


# --- What it writes down


func lines() -> Array:
	var house := HauntedHouse.of(self)
	return house.memory.get_or_add(LOG, []) as Array if house != null else []


func write(line: String) -> void:
	var log_now := lines()
	if line.is_empty() or (not log_now.is_empty() and log_now[-1] == line):
		return
	log_now.append(line)
	if log_now.size() > MOST:
		log_now.pop_front()
	_scratch = 1.2 + line.length() * 0.05
	if not book.is_read():
		book.refresh()


func _next(id: String, among: Array) -> String:
	var turn: int = _counts.get(id, 0)
	_counts[id] = turn + 1
	return among[turn % among.size()]


func _on_news(what: StringName, about: Dictionary) -> void:
	if what == &"rested":
		write((HauntedStudy.words("rested") as Dictionary).get(about.get("spirit", ""), ""))
		return
	var known := {&"deed_burned": "deed_burned", &"bookcase": "bookcase", &"study_safe": "safe", &"library_clock": "clock", &"study_tower": "tower"}
	if known.has(what):
		write((HauntedStudy.words("news") as Dictionary)[known[what]])


## Things read and used anywhere in the house, but not all of them.
func _on_event(what: StringName, about: Dictionary) -> void:
	var subject := String(about.get("subject", ""))
	if not subject.begins_with("65/") or subject.contains("StudyDaybook"):
		return
	_quiet -= 1
	if _quiet > 0:
		return
	_quiet = 4
	if what == &"item_read":
		write(_next("read", HauntedStudy.words("read") as Array))
	elif what == &"device_used":
		var thing := name_of(subject)
		if not thing.is_empty():
			write(_next("tried", HauntedStudy.words("tried") as Array) % thing)


## "65/Generated/Props/MusicPlayerPiano2/Station" is a "player piano".
static func name_of(subject: String) -> String:
	for step: String in subject.split("/"):
		var parts := step.rstrip("0123456789").capitalize().to_lower().split(" ", false)
		if parts.size() > 1 and not step.begins_with("Generated") and not step.begins_with("Station"):
			return " ".join(parts.slice(1))
	return ""


func _process(delta: float) -> void:
	_poll -= delta
	if _poll <= 0.0:
		_poll = 1.4
		_watch()
	_move_pen(delta)
	_idle -= delta
	if _idle < 0.0:
		_idle = randf_range(12.0, 26.0)
		if not book.is_read() and HauntedStudy.is_near(self, 8.0):
			_scratch = maxf(_scratch, 2.4)
			book.refresh() # The last line says what they are doing now.


func _watch() -> void:
	var house := HauntedHouse.of(self)
	if house == null or not house.is_restored:
		return
	var here := house.player_place()
	if here == _place or here.is_empty():
		return
	_place = here
	var said := (HauntedStudy.words("rooms") as Dictionary).get(here, []) as Array
	if said.is_empty():
		return
	var seen := house.memory.get_or_add(SEEN, []) as Array
	if here in seen:
		if randf() < 0.4:
			write(said[1])
	else:
		seen.append(here)
		write(said[0])


## What it says they are doing at this moment.
func now() -> String:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return ""
	var about := "away"
	if HauntedStudy.is_near(self, 2.0):
		about = "near"
	elif HauntedStudy.is_near(self, 9.0):
		about = "sit" if player.seat != null else ("walk" if player.velocity.length() > 0.4 else "still")
	var said := (HauntedStudy.words("now") as Dictionary)[about] as Array
	return said[randi() % said.size()]


static func clock_words() -> String:
	var time := Time.get_time_dict_from_system()
	var hours := ["twelve", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven"]
	var steps := ["%s o'clock", "five past %s", "ten past %s", "a quarter past %s", "twenty past %s", "nearly half past %s", "half past %s", "gone half past %s", "twenty to %s", "a quarter to %s", "ten to %s", "five to %s"]
	var part := int(time.minute) / 5
	return String(steps[part]) % hours[(int(time.hour) + (1 if part >= 8 else 0)) % 12]


# --- The pen


func _build_pen() -> void:
	_pen = pivot(INKWELL)
	var feather: Array[Vector2] = [Vector2(0.0, 0.05), Vector2(0.012, 0.075), Vector2(0.021, 0.12), Vector2(0.022, 0.17), Vector2(0.012, 0.215), Vector2(-0.004, 0.235),
		Vector2(-0.012, 0.2), Vector2(-0.013, 0.13), Vector2(-0.006, 0.08)]
	part(HauntedShapes.prism(PackedVector2Array(feather), 0.0012, Blocks.material("#2b2730 r0.8")), Vector3.ZERO, _pen)
	tube([Vector3.ZERO, Vector3(0, 0.07, 0), Vector3(0.002, 0.15, 0), Vector3(-0.003, 0.225, 0)], 0.0019, "#c9bfa4 r0.5", _pen)
	_pen.rotation = Vector3(-0.25, 0.4, -0.35)
	# The inkwell it rests in.
	lathe([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.042, 0.006), Vector2(0.03, 0.02), Vector2(0.032, 0.04), Vector2(0.022, 0.05), Vector2(0.017, 0.05), Vector2(0.016, 0.02), Vector2(0, 0.02)], Vector3(INKWELL.x, 0, INKWELL.z), "haunted_brass")


func _move_pen(delta: float) -> void:
	_scratch = maxf(_scratch - delta, 0.0)
	var busy := _scratch > 0.0 and HauntedStudy.is_near(self, 9.0) and not book.is_read()
	var to := INKWELL
	if busy:
		var time := Time.get_ticks_msec() / 1000.0
		to = NIB + Vector3(fmod(time * 0.045, 0.12) - 0.06 + sin(time * 21.0) * 0.003, absf(sin(time * 13.0)) * 0.002, sin(time * 27.0) * 0.004)
		if fmod(time, 0.55) < delta:
			sound("pen_scratch", NIB, -15.0, randf_range(0.9, 1.15))
	_pen.position = _pen.position.lerp(to, 1.0 - exp(-(9.0 if busy else 4.0) * delta))


## The open book. Its pages are written afresh each time.
class Book extends HauntedStudyReader:
	var keeper: HauntedStudyDaybook

	var _live := 0.0
	var _said := 0

	func _ready() -> void:
		data = Document.find(text).duplicate(true)
		super()
		prompt = "Read the day book"

	func is_read() -> bool:
		return player != null

	## Writes every page again, and opens at the last.
	func refresh(extra: Array = []) -> void:
		data = Document.find(text).duplicate(true)
		var written: Array = keeper.lines().duplicate()
		var pages: Array = [[{"gap": 220}, {"title": "The Day Book", "center": true, "points": 72}, {"small": "of this house, kept by nobody", "center": true}, {"line": true}]]
		var last: Array = extra if not extra.is_empty() else [keeper.now()]
		var page: Array = []
		for line: String in written:
			page.append({"hand": line, "points": 46, "color": "2a2622"})
			page.append({"gap": 4})
			if page.size() >= HauntedStudyDaybook.ON_A_PAGE * 2:
				pages.append(page)
				page = []
		if page.size() > HauntedStudyDaybook.ON_A_PAGE:
			pages.append(page)
			page = []
		for line: String in last:
			page.append({"hand": line, "points": 46, "color": "3a2a6a"})
			page.append({"gap": 4})
		if pages.size() % 2 == 0: # So that what is new is on the right, under the pen.
			pages.insert(1, [{"gap": 300}, {"small": "(Of earlier guests: see earlier volumes. There are a great many.)", "center": true}])
		pages.append(page)
		data.pages = pages
		spread = pages.size() / 2 - 1
		if _book == null:
			return
		for sheet: Node in _sheets.values():
			sheet.queue_free()
		_sheets.clear()
		_settle()

	func _begin() -> void:
		_said = 1
		_live = 5.0
		refresh([(HauntedStudy.words("reading") as Array)[0]])
		super()

	func _finish() -> void:
		super()
		keeper._scratch = 3.0

	func _process(delta: float) -> void:
		if player == null or _is_moving() or (spread + 1) * 2 < (data.pages as Array).size():
			return
		_live -= delta
		var more := HauntedStudy.words("reading") as Array
		if _live > 0.0 or _said >= more.size():
			return
		_live = randf_range(3.5, 6.0)
		_said += 1
		var said: Array = []
		for line: String in more.slice(0, _said):
			said.append(line % HauntedStudyDaybook.clock_words() if line.contains("%s") else line)
		refresh(said)
		Sounds.play(self, "pen_scratch", Vector3.ZERO, -12.0, 0.95)
