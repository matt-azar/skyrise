extends Prop
## A white book with white words: the whole of the chapter "The Whiteness of the
## Whale", which can be read only aslant.

const PAGE := Vector2(0.225, 0.30)
const LETTERS := 1080 ## On one page
const CHAPTER := 43 ## In data/moby_dick/book.json, where the front matter counts too
const AT := Vector3(0, 1.085, 0.0)
const REST := 0.42

var leaf := 0

var _pages: Array[String] = []
var _room: MobyBowerWhite
var _station: PropStation
var _sheet: SubViewport
var _labels: Array[Label] = []
var _book: Node3D
var _tilt := REST
var _goal := REST


func _ready() -> void:
	remember()
	_room = MobyBowerWhite.of(self)
	var skin := _room.paint() if _room != null else MobyBower.paint("white")
	MobyBower.add(self, "white/lectern", skin)
	_paginate()
	_sheet = SubViewport.new()
	_sheet.size = Vector2i(1440, 960)
	_sheet.disable_3d = true
	add_child(_sheet)
	var paper := ColorRect.new()
	paper.size = _sheet.size
	_sheet.add_child(paper)
	for i: int in 2:
		var label := Label.new()
		label.position = Vector2(64 + 720 * i, 50)
		label.size = Vector2(592, 870)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.clip_text = true
		Lettering.apply(label, "serif", 29, Color.BLACK)
		paper.add_child(label)
		_labels.append(label)
	_book = pivot(AT)
	var cover := _room.paint("foot", {"flat_color": 0.75}) if _room != null else skin
	for side: float in [-1.0, 1.0]:
		box(Vector3(PAGE.x + 0.012, 0.010, PAGE.y + 0.02), Vector3(side * PAGE.x / 2.0, 0.005, 0), "#ffffff", _book).material_override = cover
		box(Vector3(PAGE.x, 0.020, PAGE.y), Vector3(side * PAGE.x / 2.0, 0.018, 0), "#ffffff", _book).material_override = _room.paint("pages", {"flat_color": 0.80}) if _room != null else skin
	var open := PlaneMesh.new()
	open.size = Vector2(PAGE.x * 2.0, PAGE.y)
	var face := part(open, Vector3(0, 0.0295, 0), _book)
	var values := {"words": _sheet.get_texture(), "slant": 1.0}
	face.material_override = _room.paint("book", values, "page") if _room != null else MobyBower.paint("page", values)
	_station = station("Read the white book", "[W] [S]  Tilt the book      [A] [D]  Turn pages", Vector3(0.6, 0.3, 0.45), Vector3(0, 1.12, 0.02), Vector3(0, 1.46, 0.50), Vector3(0, 1.10, 0.01))
	_station.field_of_view = 48.0
	_station.began.connect(func() -> void: _goal = _tilt)
	_station.finished.connect(func() -> void: _goal = REST)
	_station.pressed.connect(_on_pressed)
	_show()


## The chapter in pieces that fit a page, broken between words.
func _paginate() -> void:
	var book := Building.read_json("res://data/moby_dick/book.json")
	var chapter: Dictionary = (book.chapters as Array)[CHAPTER]
	var words := (String(chapter.title).get_slice(". ", 1).to_upper().trim_suffix(".") + "\n\n" + "\n".join(PackedStringArray(chapter.paragraphs))).replace("_", "").split(" ")
	var page := ""
	for word: String in words:
		# A new paragraph may waste most of a line.
		if page.length() + page.count("\n") * 24 + word.length() > LETTERS:
			_pages.append(page.strip_edges())
			page = ""
		page += word + " "
	_pages.append(page.strip_edges())


func leaves() -> int:
	return ceili(_pages.size() / 2.0)


func _show() -> void:
	for i: int in 2:
		var number := leaf * 2 + i
		_labels[i].text = _pages[number] if number < _pages.size() else ""
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	_book.rotation.x = _tilt


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right") and leaf < leaves() - 1:
		_turn(1)
	elif event.is_action_pressed(&"left") and leaf > 0:
		_turn(-1)


func _turn(by: int) -> void:
	leaf += by
	sound("page", AT, -10.0, randf_range(0.95, 1.05))
	_show()


func _process(delta: float) -> void:
	if _station.in_use():
		_goal = clampf(_goal + _station.stick().y * delta * 0.7, -0.55, 0.95)
	if absf(_goal - _tilt) > 0.0005:
		_tilt = lerpf(_tilt, _goal, 1.0 - exp(-7.0 * delta))
		_book.rotation.x = _tilt


func capture() -> Dictionary:
	return {"leaf": leaf}


func restore(state: Dictionary) -> void:
	leaf = clampi(int(state.get("leaf", 0)), 0, leaves() - 1)
	_show()
