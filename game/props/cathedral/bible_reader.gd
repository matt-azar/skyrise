class_name CathedralBibleReader
extends LibReader
## The library's reader, open at the great Bible, with what so long a book needs besides: a page to
## choose the book and chapter from or type a reference on, a mark beside the verse that was asked
## for, and three ribbons of the player's own.

const LINE := Color("2b4a8c")

var index: CathedralBibleIndex
## The verse that was asked for, as a place, or empty.
var asked: Dictionary = {}

var _aim := -1 # The page that was asked for, which may be the right one of the pair.
var _marks: Control
var _tails: Dictionary[String, Polygon2D] = {}


## Opens the Bible where the player stopped, or at a chapter of the whole Bible and a verse in it.
static func open_bible(by: Player, chapter := -1, verse := 0) -> CathedralBibleReader:
	if is_open(by):
		LibReader._open_now.close()
	CathedralBible.lay_place(by)
	var reader := CathedralBibleReader.new()
	reader.player = by
	reader.book = LibPages.new(CathedralBible.ID, int(CathedralBible.memory(by).get("size", 1)), by)
	if chapter >= 0:
		var goal := CathedralBible.place(reader.book, chapter, verse)
		LibReader._ribbons(by)[CathedralBible.ID] = goal
		if verse > 0:
			reader.asked = goal
	LibReader._open_now = reader
	by.get_parent().add_child(reader)
	reader._aim = reader.book.page_of(LibReader.ribbon(CathedralBible.ID, by))
	reader._begin(LibReader.ribbon(CathedralBible.ID, by))
	return reader


func _ready() -> void:
	super()
	_ribbon.color = Color("cfc6ae")
	_marks = Control.new()
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marks.draw.connect(_draw_mark)
	_desk.add_child(_marks)
	_desk.move_child(_marks, _ribbon.get_index()) # Under the sheet that turns.
	for id: String in CathedralBible.RIBBONS:
		var tail := Polygon2D.new()
		tail.color = CathedralBible.RIBBONS[id]
		_desk.add_child(tail)
		_desk.move_child(tail, _sheet.get_index())
		_tails[id] = tail
	index = CathedralBibleIndex.new(self)
	add_child(index)
	move_child(index, _hint.get_index())


func handle(event: InputEvent) -> void:
	if index.visible and _reading and Engine.get_process_frames() != _began:
		_quiet = 0.0
		_hint.modulate.a = 1.0
		index.handle(event)
		return
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var number := (event as InputEventKey).physical_keycode - KEY_1
		if number >= 0 and number < CathedralBible.RIBBONS.size():
			use_ribbon(CathedralBible.RIBBONS.keys()[number], (event as InputEventKey).shift_pressed)
			return
	super(event)


func step_back() -> bool:
	return index.step_back() or super()


## Finds a passage: the pages with all the books.
func contents() -> void:
	_finish_turn()
	index.show_books(book.chapter_at(_reading_page()))
	_tell()


## Goes to a chapter of the whole Bible, and to a verse in it.
func go_to_passage(chapter: int, verse := 0) -> void:
	before = {}
	var goal := CathedralBible.place(book, chapter, verse)
	asked = goal if verse > 0 else {}
	_jump(book.page_of(goal) if verse > 0 else book.start(chapter))


func _jump(page: int) -> void:
	_aim = page
	super(page)


## Chapters are short, so many begin on the right-hand page. That counts as being there.
func _reading_page() -> int:
	return _aim if _aim in [spread, spread + 1] else super()


## The next chapter that isn't in sight, or the last that begins before these pages.
func go_by_chapter(way: int) -> void:
	_finish_turn()
	var chapter := maxi(book.chapter_at(spread), 0) if spread < book.page_count() - 2 else book.chapters.size() - 1
	if way > 0:
		while chapter < book.chapters.size() and book.start(chapter) <= spread + 1:
			chapter += 1
		if chapter < book.chapters.size():
			go_to_chapter(chapter)
	else:
		while chapter >= 0 and book.start(chapter) >= spread:
			chapter -= 1
		if chapter >= 0:
			go_to_chapter(chapter)
		else:
			_jump(0)


# The ribbons.

func ribbons() -> Dictionary:
	return CathedralBible.memory(player).get_or_add("ribbons", {})


## Goes to a ribbon, or lays it here if it isn't in the book yet or `lay` says so. A ribbon laid
## on the page where it already is comes out.
func use_ribbon(id: String, lay := false) -> void:
	_finish_turn()
	var kept := ribbons()
	if lay and kept.has(id) and _is_here(kept[id]):
		kept.erase(id)
	elif lay or not kept.has(id):
		kept[id] = book.place_of(_reading_page())
	else:
		asked = {}
		_jump(book.page_of(kept[id]))
	_draw_ribbon()
	_rustle(1.5)


func _is_here(there: Dictionary) -> bool:
	var chapter := int(there.chapter)
	if chapter >= 0 and (spread + 1 < book.start(chapter) or spread >= book.start(chapter + 1)): # Without setting its type.
		return false
	return book.page_of(there) / 2 * 2 == spread


## Where a ribbon lies, in words, or "" if it isn't in the book.
func ribbon_says(id: String) -> String:
	if not ribbons().has(id):
		return ""
	var there: Dictionary = ribbons()[id]
	var verse := CathedralBible.verse_at(book, there)
	return CathedralBible.name_of(int(there.chapter)) + (":%d" % verse if verse > 0 else "")


func _draw_ribbon() -> void:
	super()
	var leaf := _page_size()
	var wide := leaf.x * 0.015
	var order := 0
	for id: String in _tails:
		order += 1
		var tail := _tails[id]
		tail.visible = ribbons().has(id)
		if not tail.visible:
			continue
		# It lies down the page it keeps, and only its end shows on any other.
		var x := roundf(_desk.size.x / 2.0) + wide * (0.6 + 1.5 * order)
		var foot := _top() + leaf.y
		var end := foot + leaf.y * (0.014 + 0.004 * order)
		var from := _top() + leaf.y * 0.002 if _is_here(ribbons()[id]) else foot - 2.0
		tail.polygon = [Vector2(x, from), Vector2(x + wide, from), Vector2(x + wide, foot), Vector2(x + wide * 1.1, end), Vector2(x + wide * 0.6, end - leaf.y * 0.006), Vector2(x + wide * 0.1, end), Vector2(x, foot)]


# The verse.

func _draw_mark() -> void:
	if asked.is_empty() or is_turning():
		return
	for leaf: LibLeaf in _under:
		if book.chapter_at(leaf.page) != int(asked.chapter):
			continue
		var grow := leaf.size / LibPages.SHEET
		var x := leaf.position.x + (leaf.left_margin() - 44.0 if leaf.page % 2 == 0 else leaf.left_margin() + LibPages.WIDTH + 38.0) * grow.x
		for run: LibPages.Run in book.runs(leaf.page):
			if run.block == int(asked.block):
				var top := leaf.position.y + (run.at.y + run.step * 0.12) * grow.y
				_marks.draw_rect(Rect2(x, top, maxf(6.0 * grow.x, 2.0), ((run.to - run.from) * run.step - run.step * 0.16) * grow.y), LINE)


func go_to_page(page: int) -> void:
	super(page)
	_marks.queue_redraw()


func _settle() -> void:
	super()
	if _marks != null:
		_marks.queue_redraw()


func change_size() -> void:
	super()
	CathedralBible.memory(player)["size"] = book.size


func _keep() -> void:
	super()
	CathedralBible.memory(player)["place"] = place().duplicate()


func _arrange() -> void:
	super()
	if index != null:
		index.arrange()


func _tell() -> void:
	var words: Array[String]
	if index != null and index.visible:
		words = index.hints()
	elif shows_contents():
		words = ["[W] [S]  Choose", "[E]  Go there", "[A] [D]  Turn", "[Q]  Find a passage", "[Esc]  Close"]
	else:
		words = ["[A] [D]  Turn", "[W] [S]  Chapter", "[Q]  Find a passage", "[1] [2] [3]  Ribbons", "[Shift] [1] [2] [3]  Lay a ribbon here", "[F]  Size of type", "[Esc]  Close"]
	var line := "      ".join(words)
	if _hint.text != line:
		_hint.text = line
		_quiet = 0.0
		_hint.modulate.a = 1.0


## Where the pages lie on the screen, for the index.
func page_area(right: bool) -> Rect2:
	var leaf := _page_size()
	return Rect2(Vector2(roundf(_desk.size.x / 2.0) - (0.0 if right else leaf.x), _top()), leaf)
