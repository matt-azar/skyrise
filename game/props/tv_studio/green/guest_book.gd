extends Prop
## The guest book on its stand. The left page is full. The player can sign the
## right one, and it stays signed.

const PAGE := Vector2i(1100, 720)
const LONGEST := 26
const ROOM_FOR := 9

var names: Array = []

var _typed := ""
var _signed_now := false
var _station: PropStation
var _sheet: SubViewport
var _guests: Array = []


func _ready() -> void:
	remember()
	_guests = Building.read_json("res://data/tv_attic.json").guests
	_sheet = SubViewport.new()
	_sheet.size = PAGE
	_sheet.disable_3d = true
	add_child(_sheet)
	var slope := pivot(Vector3(0, 1.075, 0.0))
	slope.rotation.x = 0.42
	var paper := QuadMesh.new()
	paper.size = Vector2(0.55, 0.36)
	paper.material = AtticKit.canvas(_sheet.get_texture(), 0.14)
	part(paper, Vector3(0, 0.024, 0), slope).rotation.x = -PI / 2.0
	rounded(Vector3(0.58, 0.02, 0.38), 0.006, Vector3(0, 0.011, 0), "#7a2f1c r0.6", slope)
	tube([Vector3(0.3, 0.03, 0.12), Vector3(0.305, 0.035, -0.04)] as Array[Vector3], 0.005, "#14213d r0.25", slope)
	tube([Vector3(0.3, 0.03, 0.12), Vector3(0.298, 0.028, 0.14)] as Array[Vector3], 0.002, AtticKit.BRASS, slope)
	_station = station("Sign the guest book", "", Vector3(0.62, 0.3, 0.45), Vector3(0, 1.1, 0.02), Vector3(0, 1.52, 0.3), Vector3(0, 1.08, 0.015))
	_station.field_of_view = 60.0
	_station.pressed.connect(_pressed)
	_station.began.connect(func() -> void:
		_typed = ""
		_signed_now = false
		_station.say_hint("Type your name     [Enter]  Sign     [Esc]  Step away")
		_draw_book())
	_station.finished.connect(func() -> void:
		_typed = ""
		if _signed_now and names.size() < ROOM_FOR and not "Ivy" in names:
			names.append("Ivy") # The ink is still wet.
		_draw_book())
	_draw_book()


func capture() -> Variant:
	return names.duplicate()


func restore(state: Variant) -> void:
	names = (state as Array).duplicate()
	_draw_book()


func sign_name(new_name: String) -> void:
	new_name = new_name.strip_edges().left(LONGEST)
	if new_name.is_empty():
		return
	names.append(new_name)
	while names.size() > ROOM_FOR:
		names.pop_front()
	_signed_now = true
	sound("tv_attic_pen", Vector3(0, 1.1, 0), -6.0)
	fact("tv_guest_book")


func _pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.is_pressed():
		return
	if key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		sign_name(_typed)
		_typed = ""
	elif key.physical_keycode == KEY_BACKSPACE:
		_typed = _typed.left(-1)
	elif key.unicode >= 32 and _typed.length() < LONGEST:
		_typed += String.chr(key.unicode)
	_draw_book()


func _draw_book() -> void:
	for old: Node in _sheet.get_children():
		old.queue_free()
	var page := ColorRect.new()
	page.color = Color("efe8d6")
	page.size = PAGE
	_sheet.add_child(page)
	var fold := ColorRect.new()
	fold.color = Color("c8bda2")
	fold.position = Vector2(PAGE.x / 2.0 - 5, 0)
	fold.size = Vector2(10, PAGE.y)
	page.add_child(fold)
	_label(page, "Guests of Vesper Television", Vector2(40, 26), 30, Color("c9652a"), "serif_bold")
	_label(page, "Please sign before you go on", Vector2(PAGE.x / 2.0 + 40, 26), 30, Color("c9652a"), "serif_bold")
	for i: int in 10:
		for side: int in 2:
			var rule := ColorRect.new()
			rule.color = Color("bcb8a8")
			rule.position = Vector2(40 + side * PAGE.x / 2.0, 132 + i * 60)
			rule.size = Vector2(PAGE.x / 2.0 - 80, 2)
			page.add_child(rule)
	for i: int in _guests.size():
		var guest: Dictionary = _guests[i]
		_label(page, guest.name, Vector2(46, 82 + i * 60), 42, Color(String(guest.get("ink", "2a3a6a"))), guest.get("font", "hand"))
		_label(page, guest.get("line", ""), Vector2(300, 90 + i * 60), 28, Color("5a5648"), "hand")
	for i: int in names.size():
		var is_ivy: bool = names[i] == "Ivy"
		_label(page, names[i], Vector2(PAGE.x / 2.0 + 46, 82 + i * 60), 42, Color("3f6a3a" if is_ivy else "1c2a5a"), "script" if is_ivy else "hand")
	if _station != null and _station.in_use():
		_label(page, _typed + "_", Vector2(PAGE.x / 2.0 + 46, 82 + mini(names.size(), ROOM_FOR) * 60), 42, Color("1c2a5a"), "hand")
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


func _label(parent: Control, text: String, at: Vector2, points: int, ink: Color, font: String) -> void:
	var label := Label.new()
	label.text = text
	label.position = at
	Lettering.apply(label, font, points, ink)
	parent.add_child(label)
