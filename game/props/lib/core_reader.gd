class_name LibReader
extends CanvasLayer
## A book of the library open before the reader's eyes. `LibReader.open(player, id)`
## opens any of them from anywhere: from the hand, a lectern, a chair or a ladder.
##
## It is drawn flat over the game at the screen's own sharpness, and the room behind
## it rests, so reading for hours costs the computer almost nothing. It takes the
## player's keys until it is closed, and then hands them back to whatever had them.
##
## Every book has a ribbon, kept in Lanthorn.memory.ribbons: {"chapter", "block", "at",
## "size", "run"}. Away from the library they are kept in the save until the player is back.

signal closed
signal turned

const TURN := 0.42
const FADE := 0.3
const HINT_SECONDS := 7.0
const AWAY := "lib_reader" ## The part of the save for ribbons of books read elsewhere.
const READ_THROUGH := 6 ## Pages turned in a row, at the least, for the end to count.

static var _open_now: LibReader

var player: Player
var book: LibPages
## The left-hand page that lies open.
var spread := 0
## Where the reader was before looking at the contents, or an empty Dictionary.
var before: Dictionary = {}
var chosen := -1

var _station: LibReaderStation
var _back: TextureRect
var _dim: ColorRect
var _desk: Control
var _under: Array[LibLeaf] = []
var _sheet: Node2D
var _face: Array[LibLeaf] = [] # The front and the back of the turning sheet.
var _gloom: ColorRect
var _hint: Label
var _ribbon: Polygon2D
var _zoom: LibReaderZoom
var _tween: Tween
var _way := 0
var _to := 0
var _run := 0 # Pages turned one by one since the last jump.
var _quiet := 0.0
var _tilted := false
var _resting := false
var _reading := false
var _is_finished := false # Read to the last page. The ticket is stamped once the book is shut, where it can be seen.
var _began := 0


## Opens a book at its ribbon, or while it has none, at a place given. The reader closes
## itself on Esc.
static func open(by: Player, id: String, at: Dictionary = {}) -> LibReader:
	if is_open(by):
		_open_now.close()
	var reader := LibReader.new()
	reader.player = by
	reader.book = LibPages.new(id, int(ribbon(id, by).get("size", _usual_size(by))), by)
	_open_now = reader
	by.get_parent().add_child(reader)
	reader._begin(ribbon(id, by) if _ribbons(by).has(id) or at.is_empty() else at)
	return reader


## True while a book is open, whichever it is.
static func is_open(_from: Node) -> bool:
	return is_instance_valid(_open_now) and _open_now.is_inside_tree() and _open_now._reading


## Where the ribbon of a book lies. A new one is at the front.
static func ribbon(id: String, from: Node) -> Dictionary:
	return _ribbons(from).get(id, {"chapter": -1, "block": 0, "at": 0})


static func _ribbons(from: Node) -> Dictionary:
	return _memory(from).get_or_add("ribbons", {})


static func _usual_size(from: Node) -> int:
	return int(_memory(from).get("reading_size", 1))


static func _memory(from: Node) -> Dictionary:
	var away := Save.section(AWAY)
	var library := Lanthorn.of(from)
	if library == null or not library.is_restored:
		return away
	if not away.is_empty(): # What was read elsewhere is newer.
		(library.memory.get_or_add("ribbons", {}) as Dictionary).merge(away.get("ribbons", {}), true)
		away.erase("ribbons")
		library.memory.merge(away, true)
		away.clear()
	return library.memory


func _init() -> void:
	layer = 3


func _ready() -> void:
	_back = TextureRect.new()
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_back.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_back)
	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.color = Color(0.02, 0.022, 0.03, 0.72)
	add_child(_dim)
	_desk = Control.new()
	_desk.set_anchors_preset(Control.PRESET_FULL_RECT)
	_desk.draw.connect(_draw_binding)
	_desk.resized.connect(_arrange)
	add_child(_desk)
	var library := Lanthorn.of(self)
	var loan: Variant = (library.memory.get("borrowed", {}) as Dictionary).get(book.id) if library != null and library.memory.get("borrowed") is Dictionary else null
	var due := String(loan) if loan is String else String((loan as Dictionary).get("due", "")) if loan is Dictionary else ""
	for i: int in 2:
		_under.append(_leaf(_desk, due))
	_ribbon = Polygon2D.new()
	_ribbon.color = Color("2b4a8c")
	_desk.add_child(_ribbon)
	_sheet = Node2D.new()
	_sheet.hide()
	_desk.add_child(_sheet)
	for i: int in 2:
		_face.append(_leaf(_sheet, due))
	_gloom = ColorRect.new()
	_gloom.color = Color(0.12, 0.07, 0.03, 0.0)
	_gloom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_gloom)
	_zoom = LibReaderZoom.new()
	_zoom.wants_other.connect(_other_picture)
	add_child(_zoom)
	_hint = Label.new()
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 17)
	_hint.add_theme_color_override("font_color", Color("c9b892"))
	_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_hint.add_theme_constant_override("outline_size", 6)
	add_child(_hint)
	for part: Control in [_back, _dim, _desk, _hint] as Array[Control]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_station = LibReaderStation.new(self)
	_station.finished.connect(_end)
	add_child(_station)
	_arrange()


func _leaf(parent: Node, due: String) -> LibLeaf:
	var leaf := LibLeaf.new(book)
	leaf.page = -1
	leaf.due = due
	parent.add_child(leaf)
	return leaf


## Lies the book open at its ribbon, over a blurred picture of the room.
func _begin(place_now: Dictionary) -> void:
	_run = int(place_now.get("run", 0))
	spread = book.page_of(place_now) / 2 * 2
	var picture := get_viewport().get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	if picture != null and not picture.is_empty():
		picture.resize(maxi(picture.get_width() / 24, 8), maxi(picture.get_height() / 24, 8), Image.INTERPOLATE_BILINEAR)
		_back.texture = ImageTexture.create_from_image(picture)
	Hands.of(player) # So that F has a meaning before anything was carried.
	_began = Engine.get_process_frames()
	_reading = true
	_station.use(player)
	_settle()
	_keep()
	var library := Lanthorn.of(self)
	if library != null:
		library.tell(&"reading", {"id": book.id})
	_rustle(0.8)
	var parts: Array[CanvasItem] = [_back, _dim, _desk, _hint]
	var tween := create_tween().set_parallel()
	for part: CanvasItem in parts:
		part.modulate.a = 0.0
		tween.tween_property(part, "modulate:a", 1.0, FADE)
	tween.chain().tween_callback(func() -> void: _rest(_reading and _back.texture != null))


func _exit_tree() -> void:
	_rest(false)
	_reading = false
	LibPictures.let_go()


## Stops drawing the room, or draws it again.
func _rest(now: bool) -> void:
	if now != _resting:
		_resting = now
		get_viewport().disable_3d = now


## True from opening to closing, but not while it fades away.
func is_reading() -> bool:
	return _reading


## Closes the book from outside, as Esc does.
func close() -> void:
	_zoom.leave()
	_station.leave()


## Goes back from a picture to the page. False if there is nothing to go back from.
func step_back() -> bool:
	if not _zoom.visible:
		return false
	_zoom.leave()
	_tell()
	return true


func _end() -> void:
	if not _reading:
		return
	_finish_turn()
	_keep()
	_reading = false
	_rest(false)
	if _is_finished and is_inside_tree():
		Lanthorn.stamp(player, "reading")
	# The station hands the keys back in this same moment, so tell others after it has.
	closed.emit.call_deferred()
	if not is_inside_tree() or is_queued_for_deletion():
		return
	get_tree().call_group.call_deferred(LibOpenBook.GROUP, &"refresh")
	var tween := create_tween().set_parallel()
	for part: CanvasItem in [_back, _dim, _desk, _hint] as Array[CanvasItem]:
		tween.tween_property(part, "modulate:a", 0.0, FADE * 0.7)
	tween.chain().tween_callback(queue_free)


## Where the ribbon goes: the reader's page, not the contents.
func place() -> Dictionary:
	return before if not before.is_empty() else book.place_of(_reading_page())


func _keep() -> void:
	var here := place().duplicate()
	here["size"] = book.size
	here["run"] = _run
	var memory := _memory(player)
	(memory.get_or_add("ribbons", {}) as Dictionary)[book.id] = here
	memory["last_read"] = {"id": book.id, "place": here.duplicate()}


## The first page of the pair that has words on it.
func _reading_page() -> int:
	return spread + 1 if spread < book.first_page() and book.chapter_at(spread + 1) >= 0 else spread


func is_turning() -> bool:
	return _tween != null and _tween.is_running()


func shows_contents() -> bool:
	return not book.entries.is_empty() and spread + 1 >= LibPages.FRONT and spread < book.first_page() - 1


# What the reader does.

func handle(event: InputEvent) -> void:
	if not _reading or Engine.get_process_frames() == _began: # Not the key that opened it.
		return
	if event is InputEventMouseMotion:
		_quiet = 0.0
		_hint.modulate.a = 1.0
	if _zoom.visible:
		if event is InputEventKey and event.is_pressed() and not event.is_echo() and (event as InputEventKey).physical_keycode == KEY_Z or event.is_action_pressed(&"extra"):
			step_back()
		else:
			_zoom.handle(event)
		return
	if event is InputEventMouseMotion:
		var over := _entry_under((event as InputEventMouseMotion).position)
		if over >= 0:
			_choose(over)
		return
	if event is InputEventMouseButton:
		if event.is_pressed():
			_click(event as InputEventMouseButton)
		return
	if event is InputEventJoypadMotion: # A stick counts once for each push.
		if not (event as InputEventJoypadMotion).axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
			return
		if absf((event as InputEventJoypadMotion).axis_value) < 0.35:
			_tilted = false
			return
		if _tilted or absf((event as InputEventJoypadMotion).axis_value) < 0.6:
			return
		_tilted = true
	if event is InputEventJoypadButton and event.is_pressed():
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_UP:
				go_by_chapter(-1)
			JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_DPAD_DOWN:
				go_by_chapter(1)
			JOY_BUTTON_DPAD_LEFT:
				turn(-1)
			JOY_BUTTON_DPAD_RIGHT:
				turn(1)
			JOY_BUTTON_RIGHT_STICK:
				look_closer()
	if event.is_action_pressed(&"right", true):
		turn(1)
	elif event.is_action_pressed(&"left", true):
		turn(-1)
	elif event.is_action_pressed(&"forward", shows_contents()):
		_up_or_down(-1)
	elif event.is_action_pressed(&"back", shows_contents()):
		_up_or_down(1)
	elif event.is_action_pressed(&"extra"):
		contents()
	elif event.is_action_pressed(&"use_held"):
		if book.is_plates:
			look_closer()
		else:
			change_size()
	elif event.is_action_pressed(&"fire"):
		if shows_contents() and chosen >= 0:
			go_to_entry(chosen)
		else:
			turn(1)
	elif event is InputEventKey and event.is_pressed():
		match (event as InputEventKey).physical_keycode:
			KEY_Z:
				look_closer()
			KEY_PAGEDOWN:
				turn(1)
			KEY_PAGEUP:
				turn(-1)
			KEY_HOME:
				_jump(0)
			KEY_END:
				_jump(book.page_count() - 1)


func _up_or_down(way: int) -> void:
	if not shows_contents():
		go_by_chapter(way)
		return
	_choose(clampi((chosen if chosen >= 0 else 0) + way, 0, book.entries.size() - 1))
	var page := LibPages.FRONT + chosen / LibPages.ENTRIES
	if page / 2 * 2 != spread:
		_jump(page)


func _click(click: InputEventMouseButton) -> void:
	match click.button_index:
		MOUSE_BUTTON_LEFT:
			var entry := _entry_under(click.position)
			if entry >= 0:
				go_to_entry(entry)
			elif not _look_at(click.position):
				turn(1 if click.position.x > _desk.size.x / 2.0 else -1)
		MOUSE_BUTTON_RIGHT:
			if not book.is_plates:
				change_size()
			else:
				_look_at(click.position)
		MOUSE_BUTTON_WHEEL_DOWN:
			turn(1)
		MOUSE_BUTTON_WHEEL_UP:
			if not book.is_plates or not _look_at(click.position):
				turn(-1)


func _entry_under(point: Vector2) -> int:
	if is_turning():
		return -1
	for leaf: LibLeaf in _under:
		var entry := leaf.entry_at(leaf.get_global_transform().affine_inverse() * point)
		if entry >= 0:
			return entry
	return -1


func _choose(entry: int) -> void:
	chosen = entry
	for leaf: LibLeaf in _under:
		leaf.show_page(leaf.page, chosen)


func turn(way: int) -> void:
	var from := spread if not is_turning() else _to
	var goal := clampi(from + way * 2, 0, book.page_count() - 2)
	if goal == from:
		_finish_turn()
		return
	_run = _run + 1 if way > 0 else maxi(_run - 1, 0)
	go_to_page(goal)
	if way > 0 and goal == book.last_page() / 2 * 2 and _run >= mini(READ_THROUGH, book.last_page() / 2):
		_is_finished = true


## Goes somewhere without reading what is between.
func _jump(page: int) -> void:
	_run = 0
	go_to_page(page)


func go_by_chapter(way: int) -> void:
	if book.is_plates and book.chapters.size() == 1:
		turn(way)
		return
	var here := book.chapter_at(_reading_page())
	if here < 0:
		here = -1 if spread < book.first_page() else book.chapters.size()
	# Back goes to the start of this chapter first.
	if way < 0 and here >= 0 and here < book.chapters.size() and book.start(here) < spread:
		way = 0
	if here + way < 0:
		_jump(0)
	elif here + way < book.chapters.size():
		go_to_chapter(here + way)


func go_to_chapter(chapter: int) -> void:
	before = {}
	_jump(book.start(chapter))


## Goes to what a line of the contents names.
func go_to_entry(entry: int) -> void:
	before = {}
	var line := book.entries[entry]
	_jump(book.page_of({"chapter": line.chapter, "block": line.block, "at": 0}) if int(line.block) > 0 else book.start(line.chapter))


## Turns to the contents, or back to the page they were opened from.
func contents() -> void:
	_finish_turn()
	if shows_contents() and not before.is_empty():
		var back := before
		before = {}
		go_to_page(book.page_of(back))
		return
	if book.entries.is_empty():
		_jump(0)
		return
	var here := book.place_of(_reading_page())
	var line := 0
	for i: int in book.entries.size():
		var one := book.entries[i]
		if int(one.chapter) < int(here.chapter) or int(one.chapter) == int(here.chapter) and int(one.block) <= int(here.block):
			line = i
	before = place()
	chosen = line
	go_to_page(LibPages.FRONT + line / LibPages.ENTRIES)


## The next size of type, at the same words.
func change_size() -> void:
	_finish_turn()
	var here := book.place_of(_reading_page())
	book = LibPages.new(book.id, (book.size + 1) % LibPages.SIZES, player)
	for leaf: LibLeaf in _under + _face:
		leaf.book = book
		leaf.page = -1
	spread = book.page_of(here) / 2 * 2
	_memory(player)["reading_size"] = book.size
	_settle()
	_keep()
	turned.emit()


func go_to_page(page: int) -> void:
	_finish_turn()
	var to := clampi(page, 0, book.page_count() - 1) / 2 * 2
	if to == spread:
		_settle()
		return
	_to = to
	_way = 1 if to > spread else -1
	# The sheet that turns carries the page before on one side and the page after on the other.
	_under[0].show_page(spread if _way > 0 else to, chosen)
	_under[1].show_page(to + 1 if _way > 0 else spread + 1, chosen)
	_face[0].show_page(spread + 1 if _way > 0 else to + 1, chosen)
	_face[1].show_page(to if _way > 0 else spread, chosen)
	_sheet.show()
	_swing(0.0 if _way > 0 else 1.0)
	_rustle(randf_range(0.92, 1.06))
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_method(_swing, 0.0 if _way > 0 else 1.0, 1.0 if _way > 0 else 0.0, TURN)
	_tween.tween_callback(_land)


func _rustle(pitch: float) -> void:
	Sounds.set_up()
	var rustle := AudioStreamPlayer.new()
	rustle.stream = Sounds.stream("page")
	rustle.volume_db = -14.0
	rustle.pitch_scale = pitch
	rustle.finished.connect(rustle.queue_free)
	add_child(rustle)
	rustle.play()


## 0 has the sheet on the right, 1 on the left.
func _swing(part: float) -> void:
	var across := cos(part * PI)
	var front := across >= 0.0
	_face[0].visible = front
	_face[1].visible = not front
	var leaf := _page_size()
	# Its far edge comes toward the reader, so it stands a little taller there.
	var lift := sin(part * PI) * 0.09
	if not front:
		_sheet.transform = Transform2D(Vector2(absf(across), lift), Vector2(0, 1), Vector2(_desk.size.x / 2.0 - leaf.x * absf(across), _top() - lift * leaf.x))
	else:
		_sheet.transform = Transform2D(Vector2(absf(across), -lift), Vector2(0, 1), Vector2(_desk.size.x / 2.0, _top()))
	_gloom.color.a = sin(part * PI) * (0.3 if front else 0.16)


func _land() -> void:
	spread = _to
	if not shows_contents():
		before = {}
	_settle()
	_keep()
	turned.emit()


func _finish_turn() -> void:
	if is_turning():
		_tween.kill()
		_land()


func _settle() -> void:
	if _under.is_empty():
		return
	_sheet.hide()
	for i: int in 2:
		_under[i].show_page(spread + i, chosen)
	_draw_ribbon()
	_desk.queue_redraw()
	_tell()
	_get_ready.call_deferred()


## Sets the next chapter and fetches the next pictures, so that no page has to wait.
func _get_ready() -> void:
	if not _reading:
		return
	for page: int in [spread + 2, spread + 3, spread - 1, spread - 2]:
		if page >= book.first_page() and page < book.page_count():
			for run: LibPages.Run in book.runs(page):
				if not run.picture.is_empty():
					LibPictures.soon(run.picture)


func _tell() -> void:
	var words: Array[String] = ["[A] [D]  Turn"]
	if _zoom.visible:
		words = ["[Wheel] or [E] [F]  Closer, farther", "[A] [D]  Next picture" if _zoom.is_whole() else "[W] [A] [S] [D] or drag  Move", "[Z]  Back to the page"]
	elif shows_contents():
		words = ["[W] [S]  Choose", "[E]  Go there", "[A] [D]  Turn", "[Q]  Back to your page", "[Esc]  Close"]
	else:
		if book.entries.size() > 1:
			if not book.is_plates:
				words.append("[W] [S]  Chapter")
			words.append("[Q]  Contents")
		if not book.is_plates:
			words.append("[F]  Size of type")
		if _under[0].any_picture() != null or _under[1].any_picture() != null:
			words.append("[Z]  Look closer")
		words.append("[Esc]  Close")
	var hint := "      ".join(words)
	if _hint.text != hint:
		_hint.text = hint
		_quiet = 0.0
		_hint.modulate.a = 1.0


func _process(delta: float) -> void:
	if _reading and (not is_instance_valid(player) or player.station != _station): # Something else took the player away.
		_station.leave()
		if _reading:
			_end()
		return
	if _zoom.visible:
		_tell()
	_quiet += delta
	if _quiet > HINT_SECONDS and _hint.modulate.a > 0.0 and _reading:
		_hint.modulate.a = maxf(_hint.modulate.a - delta, 0.0)


# Pictures.

## Looks closer at the first picture on these pages.
func look_closer() -> void:
	_finish_turn()
	for leaf: LibLeaf in _under:
		var run := leaf.any_picture()
		if run != null:
			_magnify(run, Vector2(0.5, 0.5))
			return


func is_magnifying() -> bool:
	return _zoom.visible


func _look_at(point: Vector2) -> bool:
	_finish_turn()
	for leaf: LibLeaf in _under:
		var on := leaf.get_global_transform().affine_inverse() * point
		var run := leaf.picture_at(on)
		if run != null:
			_magnify(run, (leaf.on_sheet(on) - Vector2(leaf.left_margin(), 0) - run.area.position) / run.area.size)
			return true
	return false


func _magnify(run: LibPages.Run, on: Vector2, closer := 1.7) -> void:
	var picture := LibPictures.now(run.picture)
	if picture == null:
		return
	var chapter := maxi(book.chapter_at(spread), book.chapter_at(spread + 1))
	var words := ""
	for text: String in [book.paragraphs(chapter)[run.block]]:
		words = LibPages.caption(text)
	_zoom.size = _desk.size
	_zoom.look(picture, words, on, closer)
	_tell()


## The picture before or after the one shown large, turning the page for it.
func _other_picture(way: int) -> void:
	var all: Array[LibPages.Run] = []
	for page: int in [spread, spread + 1]:
		for run: LibPages.Run in book.runs(page):
			if not run.picture.is_empty():
				all.append(run)
	var at := -1
	for i: int in all.size():
		if LibPictures.now(all[i].picture) == _zoom.picture:
			at = i
	if at + way >= 0 and at + way < all.size():
		_magnify(all[at + way], Vector2(0.5, 0.5), 1.0)
		return
	for page: int in [spread + way * 2 + (0 if way > 0 else 1), spread + way * 2 + (1 if way > 0 else 0)]:
		for run: LibPages.Run in book.runs(page) if page >= 0 else []:
			if not run.picture.is_empty():
				turn(way)
				_finish_turn()
				_magnify(run, Vector2(0.5, 0.5), 1.0)
				return


# How it lies on the screen.

func _page_size() -> Vector2:
	var room := _desk.size
	var tall := minf(room.y * 0.935, room.x * 0.96 / 2.0 * LibPages.SHEET.y / LibPages.SHEET.x)
	return Vector2(roundf(tall * LibPages.SHEET.x / LibPages.SHEET.y), roundf(tall))


func _top() -> float:
	return roundf((_desk.size.y - _page_size().y) * 0.36)


func _arrange() -> void:
	if _face.is_empty() or _desk.size.y < 10.0:
		return
	var leaf := _page_size()
	var middle := roundf(_desk.size.x / 2.0)
	for i: int in 2:
		_under[i].position = Vector2(middle - leaf.x + leaf.x * i, _top())
		_under[i].size = leaf
		_face[i].size = leaf
	_gloom.size = leaf
	_hint.offset_top = -27.0
	_hint.offset_bottom = -2.0
	_draw_ribbon()
	_desk.queue_redraw()


## The boards behind the pages, and the edges of the leaves on either side.
func _draw_binding() -> void:
	var leaf := _page_size()
	var middle := roundf(_desk.size.x / 2.0)
	var part := clampf(float(spread) / book.page_count(), 0.0, 1.0)
	var deep := leaf.y * 0.018
	var boards := Rect2(middle - leaf.x - deep * 1.5, _top() - deep * 0.55, leaf.x * 2.0 + deep * 3.0, leaf.y + deep * 1.1)
	var cloth := LibBooks.cloth(book.entry)
	_desk.draw_rect(boards.grow(5.0), Color(0, 0, 0, 0.35))
	_desk.draw_rect(boards, cloth.darkened(0.35))
	_desk.draw_rect(boards, cloth, false, 2.0)
	var most := clampf(book.page_count() / 300.0, 0.25, 1.0)
	for side: int in 2:
		var thick := deep * (0.15 + most * (part if side == 0 else 1.0 - part))
		var count := maxi(roundi(thick / 2.0), 1)
		for i: int in count:
			var x := middle - leaf.x - (i + 1) * 2.0 if side == 0 else middle + leaf.x + i * 2.0
			_desk.draw_rect(Rect2(x, _top() + i * 0.6, 2.0, leaf.y - i * 1.2), Color("cbb98f").darkened(0.12 + 0.18 * (i % 2)))


## The ribbon hangs from the spine over the page it keeps.
func _draw_ribbon() -> void:
	var leaf := _page_size()
	var wide := leaf.x * 0.016
	var x := roundf(_desk.size.x / 2.0) + wide * 0.6
	var foot := _top() + leaf.y
	_ribbon.visible = spread >= book.first_page() - 1
	_ribbon.polygon = [Vector2(x, foot - 3.0), Vector2(x + wide, foot - 3.0), Vector2(x + wide * 1.3, foot + leaf.y * 0.02), Vector2(x + wide * 0.8, foot + leaf.y * 0.013), Vector2(x + wide * 0.3, foot + leaf.y * 0.021)]
