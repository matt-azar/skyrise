class_name HauntedStudyDaybook
extends HauntedProp
## Adelaide's household day book, on the big desk. Its pages are in
## data/documents/haunted_study.json, and the last two get a line for each
## spirit at rest, from data/haunted_study.json.

const ON_A_PAGE := 4
const INKWELL := Vector3(0.3, 0.02, -0.1)

var book: Book


func _ready() -> void:
	book = Book.new()
	book.name = "Book"
	book.text = "haunted_study/daybook"
	book.cloth = "#2c1a14"
	book.lies_open = true
	book.keeper = self
	add_child(book)
	_build_pen()
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var house := HauntedHouse.of(self)
	if house == null:
		return
	house.news.connect(func(what: StringName, _about: Dictionary) -> void:
		if what == &"rested" and not book.is_read():
			book.refresh())
	house.restored.connect(func() -> void: book.refresh())
	book.refresh()


## The lines for the spirits at rest.
func lines() -> Array[String]:
	var found: Array[String] = []
	var house := HauntedHouse.of(self)
	if house == null:
		return found
	var said := HauntedStudy.words("rested") as Dictionary
	for spirit: String in said:
		if house.is_rested(spirit):
			found.append(String(said[spirit]))
	return found


func _build_pen() -> void:
	var pen := pivot(INKWELL)
	var feather: Array[Vector2] = [Vector2(0.0, 0.05), Vector2(0.012, 0.075), Vector2(0.021, 0.12), Vector2(0.022, 0.17), Vector2(0.012, 0.215), Vector2(-0.004, 0.235),
		Vector2(-0.012, 0.2), Vector2(-0.013, 0.13), Vector2(-0.006, 0.08)]
	part(HauntedShapes.prism(PackedVector2Array(feather), 0.0012, Blocks.material("#2b2730 r0.8")), Vector3.ZERO, pen)
	tube([Vector3.ZERO, Vector3(0, 0.07, 0), Vector3(0.002, 0.15, 0), Vector3(-0.003, 0.225, 0)], 0.0019, "#c9bfa4 r0.5", pen)
	pen.rotation = Vector3(-0.25, 0.4, -0.35)
	# The inkwell it rests in.
	lathe([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.042, 0.006), Vector2(0.03, 0.02), Vector2(0.032, 0.04), Vector2(0.022, 0.05), Vector2(0.017, 0.05), Vector2(0.016, 0.02), Vector2(0, 0.02)], Vector3(INKWELL.x, 0, INKWELL.z), "haunted_brass")


## The open book.
class Book extends HauntedStudyReader:
	var keeper: HauntedStudyDaybook

	func _ready() -> void:
		data = Document.find(text).duplicate(true)
		super()
		prompt = "Read the day book"

	func is_read() -> bool:
		return player != null

	## Adds two pages for the spirits at rest, and opens at the last.
	func refresh() -> void:
		data = Document.find(text).duplicate(true)
		var pages: Array = data.pages
		var written := keeper.lines()
		if not written.is_empty():
			var left: Array = []
			var right: Array = []
			for i: int in written.size():
				var page := left if i < HauntedStudyDaybook.ON_A_PAGE else right
				page.append({"hand": written[i], "points": 46, "color": "2a2622"})
				page.append({"gap": 4})
			pages.append(left)
			pages.append(right)
		spread = pages.size() / 2 - 1
		if _book == null:
			return
		for sheet: Node in _sheets.values():
			sheet.queue_free()
		_sheets.clear()
		_settle()

	func _begin() -> void:
		refresh()
		super()
