class_name HauntedFrontBook
extends HauntedProp
## The visitors' book. Guests can read sixty years of visits, sign, and ask for
## a quiet night or a restless one, which the whole house goes by.

const PAGE := Vector2(0.24, 0.32)
const PIXELS := Vector2i(840, 1120)
const TILT := deg_to_rad(24)
const LONGEST := 22
const RESTLESS := "A restless one, please."
const QUIET := "A quiet one, please."

@export var top := 1.08

var guest := ""
var spread := 0

var _pages: Array = []
var _sheets: Array[SubViewport] = []
var _station: PropStation
var _typing := false
var _asking := false
var _typed := ""


func _ready() -> void:
	_pages = HauntedFrontKit.data().visitors
	spread = spreads() - 1
	var book := pivot(Vector3(0, top, 0))
	book.rotation.x = TILT
	rounded(Vector3(PAGE.x * 2 + 0.03, 0.012, PAGE.y + 0.03), 0.004, Vector3(0, -0.024, 0), "#1c0f16 r0.6", book)
	for side: float in [-1.0, 1.0]:
		var block := box(Vector3(PAGE.x, 0.018, PAGE.y), Vector3(side * PAGE.x / 2.0, -0.0095, 0), "#d8ceb2 r0.9", book)
		block.rotation.z = side * 0.02
		var view := HauntedFrontKit.sheet(self, PIXELS)
		_sheets.append(view)
		var plane := PlaneMesh.new()
		plane.size = PAGE
		plane.material = HauntedFrontKit.paper(view)
		part(plane, Vector3(side * PAGE.x / 2.0, 0.003, 0), book).rotation.z = side * 0.02
	var ribbon := box(Vector3(0.012, 0.001, 0.12), Vector3(0.0, -0.01, PAGE.y / 2.0 + 0.05), "haunted_velvet_plum", book)
	ribbon.rotation.x = 0.5
	var pen := pivot(Vector3(0.27, 0.012, 0.04), book)
	pen.rotation = Vector3(PI / 2.0, 0, 0.35)
	lathe([Vector2(0, 0), Vector2(0.003, 0.02), Vector2(0.0045, 0.06), Vector2(0.003, 0.16), Vector2(0, 0.165)], Vector3(0, -0.08, 0), "#141014 r0.3", pen)
	var normal := Vector3.UP.rotated(Vector3.RIGHT, TILT)
	_station = station("Open the visitors' book", "", Vector3(PAGE.x * 2, 0.14, PAGE.y), Vector3(0, top, 0), Vector3(0, top, 0) + normal * 0.34, Vector3(0, top, 0))
	_station.event_name = &"item_read"
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_say_keys)
	_station.finished.connect(func() -> void:
		_typing = false
		_typed = ""
		if _asking and is_inside_tree() and not is_queued_for_deletion():
			FloorManager.when_complete(_stop_asking)
		_draw())
	var house := HauntedHouse.of(self)
	if house != null:
		house.restored.connect(func() -> void:
			guest = String(house.memory.get("guest", ""))
			_draw())
	_draw()


func spreads() -> int:
	return ceili((_pages.size() + 1) / 2.0)


## Signs the book, as typing a name and Enter does.
func sign_in(name_: String) -> void:
	_typing = false
	_typed = ""
	guest = name_.strip_edges()
	if guest.is_empty():
		guest = "A caller"
	sound("hotel_pen", Vector3(0, top, 0), -6.0)
	_remember("guest", guest)
	_ask()
	_draw()


## 0 asks for a restless night, 1 for a quiet one.
func choose(which: int) -> void:
	_asking = false
	Captions.offer(self, [])
	_remember("quiet", which == 1)
	var house := HauntedHouse.of(self)
	if house != null:
		house.tell(&"night", {"quiet": which == 1})
	Captions.say(self, "The house settles. It will not startle you." if which == 1 else "Somewhere upstairs, a door opens to listen.")
	_draw()
	_say_keys()


func _remember(what: String, value: Variant) -> void:
	var house := HauntedHouse.of(self)
	if house != null:
		house.memory[what] = value


func _ask() -> void:
	_asking = true
	Captions.say(self, "What sort of night would you like?", 60.0)
	Captions.offer(self, [RESTLESS, QUIET])
	_say_keys()


## Takes the question away when the visitor leaves without answering.
func _stop_asking() -> void:
	_asking = false
	if is_inside_tree():
		Captions.offer(self, [])
		Captions.say(self, "As it comes, then.", 2.5)


func _on_pressed(event: InputEvent) -> void:
	if _typing:
		_type(event)
	elif _asking:
		var picked := Captions.picked(event)
		if picked in [0, 1]:
			choose(picked)
		elif event.is_action_pressed(&"left"):
			choose(0)
		elif event.is_action_pressed(&"right"):
			choose(1)
	elif event.is_action_pressed(&"right"):
		_turn(1)
	elif event.is_action_pressed(&"left"):
		_turn(-1)
	elif event.is_action_pressed(&"interact"):
		if spread < spreads() - 1:
			_turn(1)
		elif guest.is_empty():
			_typing = true
			_draw()
			_say_keys()
		else:
			_ask()


func _type(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.is_action_pressed(&"interact"):
		sign_in(_typed)
		return
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	get_viewport().set_input_as_handled()
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		sign_in(_typed)
		return
	if key.keycode == KEY_BACKSPACE:
		_typed = _typed.left(-1)
	elif key.unicode >= 32 and key.unicode != 127 and _typed.length() < LONGEST:
		_typed += char(key.unicode)
	_draw()


func _turn(step: int) -> void:
	if spread + step < 0 or spread + step >= spreads():
		return
	spread += step
	sound("page", Vector3(0, top, 0), -8.0, randf_range(0.9, 1.0))
	_draw()
	_say_keys()


func _say_keys() -> void:
	if _typing:
		_station.say_hint("Type your name      [Enter]  Sign")
	elif _asking:
		_station.say_hint("[1]  Restless      [2]  Quiet")
	elif spread == spreads() - 1:
		_station.say_hint(("[E]  Sign the book" if guest.is_empty() else "[E]  Change the kind of night") + "      [A]  Earlier visitors")
	else:
		_station.say_hint("[A] [D]  Turn pages")


func _draw() -> void:
	for side: int in 2:
		var number := spread * 2 + side
		var rows: Array = []
		var title := "Tonight"
		if number < _pages.size():
			rows = _pages[number].rows
			title = _pages[number].year
		elif _typing:
			rows = [["Tonight", _typed + "_", ""]]
		elif guest.is_empty():
			rows = [["Tonight", "", "Your name here. We have kept the line."]]
		else:
			var house := HauntedHouse.of(self)
			var quiet: bool = house != null and house.memory.get("quiet", false)
			rows = [["Tonight", guest, QUIET if quiet else RESTLESS], HauntedFrontKit.data().echo]
		HauntedFrontKit.show_on(_sheets[side], _page(title, rows))


func _page(title: String, rows: Array) -> Control:
	var page := ColorRect.new()
	page.color = Color("e2d8bc")
	page.size = PIXELS
	HauntedFrontKit.write(page, title, "serif_bold", 50, Color("5a1f2c"), Rect2(40, 24, 760, 70), HORIZONTAL_ALIGNMENT_CENTER)
	HauntedFrontKit.rule(page, Rect2(40, 100, 760, 3), Color("5a1f2c"))
	var inks: Array[String] = ["2a2622", "25304a", "3a2030", "24382c", "2a2622"]
	for i: int in rows.size():
		var y := 116.0 + i * 192.0
		var ink := Color(inks[i % inks.size()])
		HauntedFrontKit.write(page, rows[i][0], "serif", 26, Color("7a5a4a"), Rect2(44, y, 760, 34))
		HauntedFrontKit.write(page, rows[i][1], "script" if i % 2 == 0 else "hand", 58, ink, Rect2(44, y + 30, 760, 70))
		HauntedFrontKit.write(page, rows[i][2], "hand", 42, ink.lightened(0.12), Rect2(70, y + 96, 730, 88))
		HauntedFrontKit.rule(page, Rect2(40, y + 187, 760, 2), Color("a8b0ac"))
	return page
