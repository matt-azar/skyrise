class_name MobyLibraryReader
extends CanvasLayer
## The novel open before the reader's eyes. It is drawn flat over the game at the
## screen's own sharpness, and the room behind it rests, so reading for hours costs
## the computer almost nothing.
##
## Its owner passes it input events and hears `closed`.

signal closed
signal turned

const TURN := 0.42
const FADE := 0.3
const HINT := "[A] [D]  Turn      [W] [S]  Chapter      [Q]  Contents      [F]  Size of type      [Esc]  Close"
const HINT_CONTENTS := "[W] [S]  Choose      [E]  Go there      [A] [D]  Turn      [Q]  Back to your page      [Esc]  Close"
const HINT_SECONDS := 7.0

var book: MobyLibraryPages
## The left-hand page that lies open.
var spread := 0
## Where the reader was before looking at the contents, or an empty Dictionary.
var before: Dictionary = {}
var chosen := -1

var _back: TextureRect
var _dim: ColorRect
var _desk: Control
var _under: Array[MobyLibraryLeaf] = []
var _sheet: Node2D
var _face: Array[MobyLibraryLeaf] = [] # The front and the back of the turning sheet.
var _gloom: ColorRect
var _hint: Label
var _ribbon: Polygon2D
var _tween: Tween
var _way := 0
var _to := 0
var _quiet := 0.0
var _tilted := false
var _resting := false


func _init(new_book: MobyLibraryPages) -> void:
	book = new_book
	layer = 3


func _ready() -> void:
	_back = TextureRect.new()
	_back.set_anchors_preset(Control.PRESET_FULL_RECT)
	_back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_back.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(_back)
	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.color = Color(0.03, 0.022, 0.016, 0.72)
	add_child(_dim)
	_desk = Control.new()
	_desk.set_anchors_preset(Control.PRESET_FULL_RECT)
	_desk.draw.connect(_draw_binding)
	_desk.resized.connect(_arrange)
	add_child(_desk)
	for i: int in 2:
		_under.append(_leaf(_desk))
	_ribbon = Polygon2D.new()
	_ribbon.color = Color("7c2f22")
	_desk.add_child(_ribbon)
	_sheet = Node2D.new()
	_sheet.hide()
	_desk.add_child(_sheet)
	for i: int in 2:
		_face.append(_leaf(_sheet))
	_gloom = ColorRect.new()
	_gloom.color = Color(0.12, 0.07, 0.03, 0.0)
	_sheet.add_child(_gloom)
	_hint = Label.new()
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override("font_size", 17)
	_hint.add_theme_color_override("font_color", Color("c9b892"))
	add_child(_hint)
	_arrange()
	_settle()
	_tell()


func _leaf(parent: Node) -> MobyLibraryLeaf:
	var leaf := MobyLibraryLeaf.new(book)
	leaf.page = -1
	parent.add_child(leaf)
	return leaf


## Opens the book at a place, over a blurred picture of the room.
func open_at(place: Dictionary) -> void:
	spread = book.page_of(place) / 2 * 2
	var picture := get_viewport().get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	if picture != null and not picture.is_empty():
		picture.resize(maxi(picture.get_width() / 24, 8), maxi(picture.get_height() / 24, 8), Image.INTERPOLATE_BILINEAR)
		_back.texture = ImageTexture.create_from_image(picture)
	_settle()
	var parts: Array[CanvasItem] = [_back, _dim, _desk, _hint]
	var tween := create_tween().set_parallel()
	for part: CanvasItem in parts:
		part.modulate.a = 0.0
		tween.tween_property(part, "modulate:a", 1.0, FADE)
	tween.chain().tween_callback(func() -> void: _rest(_back.texture != null))


func _exit_tree() -> void:
	_rest(false)


## Stops drawing the room, or draws it again.
func _rest(now: bool) -> void:
	if now != _resting:
		_resting = now
		get_viewport().disable_3d = now


func close() -> void:
	_finish_turn()
	_rest(false)
	closed.emit()
	var tween := create_tween().set_parallel()
	for part: CanvasItem in [_back, _dim, _desk, _hint] as Array[CanvasItem]:
		tween.tween_property(part, "modulate:a", 0.0, FADE * 0.7)
	tween.chain().tween_callback(queue_free)


## Where to put the ribbon: the reader's page, not the contents.
func place() -> Dictionary:
	return before if not before.is_empty() else book.place_of(_reading_page())


## The first page of the pair that has words on it.
func _reading_page() -> int:
	return spread + 1 if spread < book.first_page() and book.chapter_at(spread + 1) >= 0 else spread


func is_turning() -> bool:
	return _tween != null and _tween.is_running()


func shows_contents() -> bool:
	return spread + 1 >= MobyLibraryPages.FRONT and spread < book.first_page() - 1


# What the reader does.

func handle(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_quiet = 0.0
		_hint.modulate.a = 1.0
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
		change_size()
	elif event.is_action_pressed(&"fire"):
		if shows_contents() and chosen >= 0:
			go_to_chapter(chosen)
		else:
			turn(1)
	elif event is InputEventKey and event.is_pressed():
		match (event as InputEventKey).physical_keycode:
			KEY_PAGEDOWN:
				turn(1)
			KEY_PAGEUP:
				turn(-1)
			KEY_HOME:
				go_to_page(0)
			KEY_END:
				go_to_page(book.page_count() - 1)


func _up_or_down(way: int) -> void:
	if not shows_contents():
		go_by_chapter(way)
		return
	_choose(clampi((chosen if chosen >= 0 else 0) + way, 0, MobyLibraryPages.chapter_count() - 1))
	var page := MobyLibraryPages.FRONT + chosen / MobyLibraryPages.ENTRIES
	if page / 2 * 2 != spread:
		go_to_page(page)


func _click(click: InputEventMouseButton) -> void:
	match click.button_index:
		MOUSE_BUTTON_LEFT:
			var entry := _entry_under(click.position)
			if entry >= 0:
				go_to_chapter(entry)
			else:
				turn(1 if click.position.x > _desk.size.x / 2.0 else -1)
		MOUSE_BUTTON_RIGHT:
			change_size()
		MOUSE_BUTTON_WHEEL_DOWN:
			turn(1)
		MOUSE_BUTTON_WHEEL_UP:
			turn(-1)


func _entry_under(point: Vector2) -> int:
	if is_turning():
		return -1
	for leaf: MobyLibraryLeaf in _under:
		var entry := leaf.entry_at(leaf.get_global_transform().affine_inverse() * point)
		if entry >= 0:
			return entry
	return -1


func _choose(chapter: int) -> void:
	chosen = chapter
	for leaf: MobyLibraryLeaf in _under:
		leaf.show_page(leaf.page, chosen)


func turn(way: int) -> void:
	go_to_page((spread if not is_turning() else _to) + way * 2)


func go_by_chapter(way: int) -> void:
	var here := book.chapter_at(_reading_page())
	if here < 0:
		here = -1 if spread < book.first_page() else MobyLibraryPages.chapter_count()
	# Back goes to the start of this chapter first.
	if way < 0 and here >= 0 and here < MobyLibraryPages.chapter_count() and book.start(here) < spread:
		way = 0
	if here + way < 0:
		go_to_page(0)
	elif here + way < MobyLibraryPages.chapter_count():
		go_to_chapter(here + way)


func go_to_chapter(chapter: int) -> void:
	before = {}
	go_to_page(book.start(chapter))


## Turns to the contents, or back to the page they were opened from.
func contents() -> void:
	_finish_turn()
	if shows_contents() and not before.is_empty():
		var back := before
		before = {}
		go_to_page(book.page_of(back))
		return
	var chapter := maxi(book.chapter_at(_reading_page()), 0)
	before = place()
	chosen = chapter
	go_to_page(MobyLibraryPages.FRONT + chapter / MobyLibraryPages.ENTRIES)


## The next size of type, at the same words.
func change_size() -> void:
	_finish_turn()
	var here := book.place_of(_reading_page())
	var larger := MobyLibraryPages.new((book.size + 1) % MobyLibraryPages.SIZES.size())
	book = larger
	for leaf: MobyLibraryLeaf in _under + _face:
		leaf.book = larger
		leaf.page = -1
	spread = book.page_of(here) / 2 * 2
	_settle()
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
	Sounds.set_up()
	var rustle := AudioStreamPlayer.new()
	rustle.stream = Sounds.stream("page")
	rustle.volume_db = -14.0
	rustle.pitch_scale = randf_range(0.92, 1.06)
	rustle.finished.connect(rustle.queue_free)
	add_child(rustle)
	rustle.play()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_method(_swing, 0.0 if _way > 0 else 1.0, 1.0 if _way > 0 else 0.0, TURN)
	_tween.tween_callback(_land)
	turned.emit()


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
	_settle()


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
	# Set the next chapter now, so that no page has to wait for it.
	var next := book.chapter_at(mini(spread + 3, book.page_count()))
	if next >= 0:
		book.pages.call_deferred(next)


func _tell() -> void:
	var hint := HINT_CONTENTS if shows_contents() else HINT
	if _hint.text != hint:
		_hint.text = hint
		_quiet = 0.0
		_hint.modulate.a = 1.0


func _process(delta: float) -> void:
	_quiet += delta
	if _quiet > HINT_SECONDS and _hint.modulate.a > 0.0:
		_hint.modulate.a = maxf(_hint.modulate.a - delta, 0.0)


# How it lies on the screen.

func _page_size() -> Vector2:
	var room := _desk.size
	var tall := minf(room.y * 0.935, room.x * 0.96 / 2.0 * MobyLibraryPages.SHEET.y / MobyLibraryPages.SHEET.x)
	return Vector2(roundf(tall * MobyLibraryPages.SHEET.x / MobyLibraryPages.SHEET.y), roundf(tall))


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
	_desk.draw_rect(boards.grow(5.0), Color(0, 0, 0, 0.35))
	_desk.draw_rect(boards, Color("3a2219"))
	_desk.draw_rect(boards, Color("5a3828"), false, 2.0)
	for side: int in 2:
		var thick := deep * (0.15 + 1.0 * (part if side == 0 else 1.0 - part))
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
