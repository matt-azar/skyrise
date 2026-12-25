class_name ElevatorPanel
extends Prop
## The buttons in the elevator, on both sides of its door, facing +Z. One panel
## has a button for every stop. The other has a keypad, a display and a button
## that picks a floor at random.
##
## Typing a floor's number on the keyboard works anywhere in the cab, and goes
## there after a moment, or at once with Enter.

signal chosen(level: int)
signal doors_wanted(open: bool)

const COLUMNS := 4
const APART := 0.86 ## From the middle of the door to the middle of a panel.
const TARGET := 0.078 ## The part of a button that can be aimed at.
const TYPING_SECONDS := 1.4
const LONGEST := 3

const BRASS := "hotel_gold"
const ONYX := "#15110e r0.16 m0.25"
const IVORY := Color("#f4e6c8")
const AMBER := Color(1.0, 0.72, 0.3)

## Whether the passenger can type now.
var may_type := func() -> bool: return false

var _numbers: Dictionary[int, Label3D] = {}
var _halo: MeshInstance3D
var _halos: Dictionary[int, MeshInstance3D] = {}
var _big: Label3D
var _small: Label3D
var _typed := ""
var _wait := 0.0
var _level := 1
var _ring: Mesh
var _face: Mesh


func _ready() -> void:
	set_process(false)
	# Turned lathes point up, so buttons are pivots that point out of the wall.
	_ring = Shapes.lathe([Vector2(0.0255, 0), Vector2(0.034, 0), Vector2(0.0355, 0.003), Vector2(0.034, 0.008),
			Vector2(0.0295, 0.0095), Vector2(0.0265, 0.0075), Vector2(0.0255, 0.003)], Blocks.material(BRASS), 32)
	_face = Shapes.lathe([Vector2(0, 0.001), Vector2(0.0258, 0.001), Vector2(0.0252, 0.005), Vector2(0.018, 0.0072),
			Vector2(0, 0.008)], Blocks.material(ONYX), 32)
	_build_stops()
	_build_keypad()
	show_level(_level)
	Visited.whenever(self, _show_names)


## Lights a stop's button while the elevator is on its way there.
func light(level: int, lit: bool) -> void:
	if not _numbers.has(level):
		return
	_numbers[level].modulate = AMBER if lit else IVORY
	if lit and not _halos.has(level):
		var glow := Shapes.lathe([Vector2(0.0255, 0.0062), Vector2(0.0275, 0.0062), Vector2(0.0275, 0.0102), Vector2(0.0255, 0.0102)],
				Blocks.material("#ffb84d g2.6"), 32)
		_halos[level] = part(glow, Vector3.ZERO, _numbers[level].get_parent().get_node(^"Cap") as Node3D)
	if _halos.has(level):
		_halos[level].visible = lit


func show_level(level: int) -> void:
	_level = level
	if _typed.is_empty():
		_display(Building.label_of(level), "")


## What a stop is called on the way there.
func show_ride(stop: Dictionary) -> void:
	_small.text = Visited.name_of(stop).to_upper()


## Levels get their names once the player has been there.
func _show_names() -> void:
	for level: int in _numbers:
		(_numbers[level].get_parent() as Interactable).prompt = Visited.line_of(Building.stop_at(level))


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key.pressed or key.echo or not may_type.call():
		return
	var code := key.physical_keycode
	if code >= KEY_0 and code <= KEY_9:
		type(str(code - KEY_0))
	elif code >= KEY_KP_0 and code <= KEY_KP_9:
		type(str(code - KEY_KP_0))
	elif code == KEY_MINUS or code == KEY_KP_SUBTRACT:
		type("B")
	elif _typed.is_empty():
		return
	elif code == KEY_ENTER or code == KEY_KP_ENTER:
		go()
	elif code == KEY_BACKSPACE:
		_typed = _typed.left(-1)
		_wait = TYPING_SECONDS
		_show_typed()
	else:
		return
	get_viewport().set_input_as_handled()


## One key of the keypad or the keyboard.
func type(sign_text: String) -> void:
	if _typed.length() >= LONGEST:
		_typed = ""
	_typed += sign_text
	_wait = TYPING_SECONDS
	sound("button", Vector3(-APART, 1.3, 0), -14.0, 1.25)
	_show_typed()
	set_process(true)


func go() -> void:
	var stop := find(_typed)
	var asked := _typed
	_typed = ""
	set_process(false)
	if asked.is_empty():
		return
	if stop.is_empty():
		_display("--", "NO STOP AT " + asked)
		_tell("The elevator does not stop at %s." % asked)
		sound("office80_buzzer", Vector3(-APART, 1.5, 0), -18.0)
		return
	show_level(_level)
	show_ride(stop)
	chosen.emit(int(stop.level))


## Rides to a floor picked at random.
func go_anywhere() -> void:
	_typed = "" # Or a number typed just before would still count.
	set_process(false)
	var stop := anywhere_but(_level)
	show_level(_level)
	show_ride(stop)
	chosen.emit(int(stop.level))


## A stop on some other floor than the one at `level`. Every floor is as likely
## as the next, however many storeys it has.
static func anywhere_but(level: int) -> Dictionary:
	var here: String = Building.stop_at(level).get("floor", "")
	var by_floor: Dictionary[String, Array] = {}
	for stop: Dictionary in Building.stops():
		if stop.floor != here:
			by_floor.get_or_add(stop.floor, []).append(stop)
	return by_floor[by_floor.keys().pick_random()].pick_random()


## The stop somebody means by what they typed, or an empty dictionary.
static func find(typed: String) -> Dictionary:
	for stop: Dictionary in Building.stops():
		if typed == String(stop.label).to_upper() or typed == str(int(stop.level)) \
				or (typed.begins_with("B") and int(stop.level) <= 0 and typed.substr(1) == str(absi(int(stop.level)))):
			return stop
	return {}


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		go()


func _show_typed() -> void:
	var stop := find(_typed)
	_display(_typed + "_", Visited.name_of(stop).to_upper() if not stop.is_empty() else "")
	_tell("Floor %s   %s      [Enter]  Go" % [_typed, Visited.name_of(stop)] if not stop.is_empty() else "Floor " + _typed)


func _display(big: String, small: String) -> void:
	_big.text = big
	_small.text = small


func _tell(text: String) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		player.hint_changed.emit(text)


## Stops fill rows of four from the bottom, as many as the panel has room for.
func _build_stops() -> void:
	var stops := Building.stops()
	var rows := ceili(stops.size() / float(COLUMNS))
	var step := minf(0.092, 1.08 / maxi(rows - 1, 1))
	var foot := 1.0
	var top := foot + (rows - 1) * step
	var middle := (top + 0.78) / 2.0
	_plate(Vector3(APART, middle + 0.045, 0), Vector2(0.43, top - 0.78 + 0.21))
	_engrave("SKYRISE", 0.034, Vector3(APART, top + 0.092, 0.0075), "deco")
	var small := clampf(step / 0.092, 0.72, 1.0)
	for i: int in stops.size():
		var stop: Dictionary = stops[i]
		var level := int(stop.level)
		var at := Vector3(APART + ((i % COLUMNS) - (COLUMNS - 1) / 2.0) * 0.092, foot + floori(i / float(COLUMNS)) * step, 0.006)
		var button := _button(stop.label, "", at, small, func() -> void:
			show_ride(stop)
			chosen.emit(level), minf(TARGET, step))
		button.name = "Stop%d" % level
		_numbers[level] = button.get_node(^"Label")
	var open := _button("", "Open doors", Vector3(APART - 0.07, 0.86, 0.006), 1.1, func() -> void: doors_wanted.emit(true))
	open.name = "OpenButton"
	_arrows(open, 1.0)
	var close := _button("", "Close doors", Vector3(APART + 0.07, 0.86, 0.006), 1.1, func() -> void: doors_wanted.emit(false))
	close.name = "CloseButton"
	_arrows(close, -1.0)


func _build_keypad() -> void:
	var x := -APART
	_plate(Vector3(x, 1.42, 0), Vector2(0.36, 0.684))
	_engrave("CHOOSE YOUR FLOOR", 0.017, Vector3(x, 1.725, 0.0075), "deco")
	part(Blocks.rounded_mesh(Vector3(0.3, 0.13, 0.008), 0.003, BRASS), Vector3(x, 1.63, 0.008))
	part(Blocks.box_mesh(Vector3(0.28, 0.11, 0.004), "#0b0908 r0.12"), Vector3(x, 1.63, 0.0115))
	_big = words("", 0.07, Vector3(x, 1.642, 0.0145), AMBER, "sign")
	_small = words("", 0.0125, Vector3(x, 1.59, 0.0145), AMBER, "sign")
	for label: Label3D in [_big, _small]:
		label.shaded = false
		label.visibility_range_end = 4.0
	var keys := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "B", "0", "GO"]
	for i: int in keys.size():
		var id: String = keys[i]
		var at := Vector3(x + (i % 3 - 1) * 0.085, 1.485 - floori(i / 3.0) * 0.085, 0.006)
		var key := _button(id, "Go" if id == "GO" else "Press " + id, at, 1.05, go if id == "GO" else type.bind(id))
		key.name = "Key" + id
		if id == "GO":
			(key.get_node(^"Label") as Label3D).modulate = AMBER
	_build_random(Vector3(x, 1.135, 0.006))


## A wide button under the keypad.
func _build_random(at: Vector3) -> void:
	var button := handle("Random floor", Vector3(0.25, 0.055, 0.04), at, func(_player: Player) -> void:
		sound("button", at, -14.0)
		go_anywhere())
	button.name = "RandomButton"
	var cap := pivot(Vector3.ZERO, button)
	cap.name = "Cap"
	part(Blocks.rounded_mesh(Vector3(0.25, 0.052, 0.012), 0.005, BRASS), Vector3.ZERO, cap)
	part(Blocks.rounded_mesh(Vector3(0.238, 0.04, 0.016), 0.005, ONYX), Vector3.ZERO, cap)
	_press_in(button, cap)
	var label := words("RANDOM FLOOR", 0.028, Vector3(0, 0, 0.0095), IVORY, "sign", cap)
	label.name = "Label"
	label.visibility_range_end = 4.0


func _plate(at: Vector3, size: Vector2) -> void:
	part(Blocks.rounded_mesh(Vector3(size.x + 0.012, size.y + 0.012, 0.006), 0.0028, BRASS), at + Vector3(0, 0, 0.001))
	part(Blocks.rounded_mesh(Vector3(size.x, size.y, 0.008), 0.003, "#3a2c20 r0.34 m0.75"), at + Vector3(0, 0, 0.002))


func _engrave(text: String, height: float, at: Vector3, font: String) -> void:
	words(text, height, at, Color("#d9b06a"), font).visibility_range_end = 5.0


## `tall` is how high the part that can be aimed at is. Rows closer together than
## TARGET need less, or a button would cover part of the one below.
func _button(text: String, prompt: String, at: Vector3, size: float, action: Callable, tall := TARGET) -> Interactable:
	var button := handle(prompt, Vector3(TARGET, tall, 0.04), at, func(_player: Player) -> void:
		sound("button", at, -14.0)
		action.call())
	var cap := pivot(Vector3.ZERO, button)
	cap.name = "Cap"
	cap.scale = Vector3.ONE * size
	cap.rotation.x = PI / 2.0
	part(_ring, Vector3.ZERO, cap)
	part(_face, Vector3.ZERO, cap)
	_press_in(button, cap)
	var label := words(text, (0.03 if text.length() < 3 else 0.022) * size, Vector3(0, 0, 0.0105 * size), IVORY, "sign", button)
	label.name = "Label"
	label.visibility_range_end = 4.0
	return button


## The cap goes in a little when the button is used.
func _press_in(button: Interactable, cap: Node3D) -> void:
	button.used.connect(func(_player: Player) -> void:
		var push := create_tween()
		push.tween_property(cap, "position:z", -0.003, 0.05)
		push.tween_property(cap, "position:z", 0.0, 0.12))


## Two triangles, pointing apart or together.
func _arrows(button: Node3D, way: float) -> void:
	for side: float in [-1.0, 1.0]:
		var tip := side * way
		var outline := PackedVector2Array([Vector2(tip * 0.0055, 0), Vector2(-tip * 0.0055, 0.0075), Vector2(-tip * 0.0055, -0.0075)])
		part(Shapes.prism(outline, 0.001, Blocks.material("#f4e6c8 r0.5 g0.35")), Vector3(side * 0.0095, 0, 0.0095), button)
