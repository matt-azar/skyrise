class_name ElevatorPanel
extends Prop
## The buttons in the elevator, on both sides of its door, facing +Z. One panel
## has a button for every level, also for the finale's. The other has a display and a big question
## mark, which goes to a floor the player has not been to. It is the only way to
## a new one: the others work once any storey of their floor has been visited, and
## in the finale only where this elevator stops.
##
## Typing a floor's number on the keyboard works anywhere in the cab, and goes
## there after a moment, or at once with Enter.

signal chosen(level: int)
signal doors_wanted(open: bool)

const COLUMNS := 6
const ACROSS := 0.066 ## From one column to the next.
const APART := 0.86 ## From the middle of the door to the middle of a panel.
const TYPING_SECONDS := 1.4
const LONGEST := 3
const REACH := Vector3(0.078, 0.078, 0.04) ## How large a button is to the player's aim.

const BRASS := "hotel_gold"
const ONYX := "#15110e r0.16 m0.25"
const IVORY := Color("#f4e6c8")
const AMBER := Color(1.0, 0.72, 0.3)
const UNLIT := Color("#5d564a") ## A number that does not work, or not yet.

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
var _only := 0
var _single: Node3D
var _question: Interactable


func _ready() -> void:
	set_process(false)
	_build_stops()
	_build_question()
	show_level(_level)
	Visited.whenever(self, _show_names)


## A button's rim and its cap. Turned lathes point up, so buttons are pivots that point
## out of the wall.
static func ring_mesh() -> Mesh:
	return Shapes.lathe([Vector2(0.0255, 0), Vector2(0.034, 0), Vector2(0.0355, 0.003), Vector2(0.034, 0.008),
			Vector2(0.0295, 0.0095), Vector2(0.0265, 0.0075), Vector2(0.0255, 0.003)], Blocks.material(BRASS), 32)


static func face_mesh() -> Mesh:
	return Shapes.lathe([Vector2(0, 0.001), Vector2(0.0258, 0.001), Vector2(0.0252, 0.005), Vector2(0.018, 0.0072),
			Vector2(0, 0.008)], Blocks.material(ONYX), 32)


## One large button instead of all the others, for an elevator with one stop. 0 brings
## the others back.
func offer_only(level: int) -> void:
	if level == _only:
		return
	_only = level
	_typed = ""
	set_process(false)
	for node: Node in get_children():
		if node is Node3D and node != _single:
			(node as Node3D).visible = level == 0
			node.process_mode = PROCESS_MODE_INHERIT if level == 0 else PROCESS_MODE_DISABLED
	if _single != null:
		_single.queue_free()
		_single = null
	if level == 0:
		return
	_single = pivot(Vector3.ZERO)
	_single.name = "Single"
	_plate(Vector3(APART, 1.3, 0), Vector2(0.2, 0.34), _single)
	var button := _button(Building.label_of(level), "Go up" if level > 1 else "Go to the lobby", Vector3(APART, 1.3, 0.006), 2.0,
			func() -> void: chosen.emit(level), Vector3(0.18, 0.18, 0.04), _single)
	button.name = "Stop%d" % level


## Lights a stop's button while the elevator is on its way there.
func light(level: int, lit: bool) -> void:
	if not _numbers.has(level):
		return
	_numbers[level].modulate = AMBER if lit else _color_of(level)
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


## Where the elevator is going, from the press of the button until it is there.
func show_ride(stop: Dictionary) -> void:
	_big.text = String(stop.label)
	_small.text = Visited.name_of(stop).to_upper()


## Levels get their names once the player has been there, and their buttons light up
## once the floor has been visited.
func _show_names() -> void:
	for level: int in _numbers:
		var stop := Building.stop_at(level)
		(_numbers[level].get_parent() as Interactable).prompt = Visited.line_of(stop) + _why_not(stop)
		_numbers[level].modulate = _color_of(level)
	_question.prompt = "Go to a new floor" if has_new_floors() else "Go to a random floor"


func _why_not(stop: Dictionary) -> String:
	if can_choose(stop):
		return ""
	return "  (no stop)" if Visited.has_floor(stop.floor) else "  (not visited)"


func _color_of(level: int) -> Color:
	return IVORY if can_choose(Building.stop_at(level)) else UNLIT


## Whether a stop's own button and number work.
static func can_choose(stop: Dictionary) -> bool:
	var level := int(stop.level)
	return Finale.is_served(level) if Finale.includes(level) else Visited.has_floor(stop.floor)


## Rides to a stop the player chose by its number, if they have been to that floor.
func _choose(stop: Dictionary) -> void:
	_typed = ""
	set_process(false)
	if can_choose(stop):
		chosen.emit(int(stop.level))
		return
	if Visited.has_floor(stop.floor):
		_display(String(stop.label), "NO STOP")
		_tell("The elevator does not stop at %s." % stop.label)
	else:
		_display(String(stop.label), "NOT VISITED")
		_tell("Press the question mark to visit a new floor.")
	sound("office80_buzzer", Vector3(-APART, 1.5, 0), -18.0)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key.pressed or key.echo or _only != 0 or not may_type.call():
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


## One key of the keyboard.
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
	_choose(stop)


## Rides to a floor the player has not been to, picked at random.
func go_somewhere_new() -> void:
	_typed = "" # Or a number typed just before would still count.
	set_process(false)
	var stop := somewhere_new(_level)
	chosen.emit(int(stop.level))


static func has_new_floors() -> bool:
	return Finale.is_next() or Building.stops().any(func(stop: Dictionary) -> bool: return not Visited.has_floor(stop.floor))


## A stop on a floor nobody has visited. Every such floor is as likely as the next,
## however many storeys it has. Once all are visited it is the start of the finale,
## and after that any other floor than the one at `level`.
static func somewhere_new(level: int) -> Dictionary:
	var stops := Building.stops()
	var left := stops.filter(func(stop: Dictionary) -> bool: return not Visited.has_floor(stop.floor))
	if left.is_empty() and Finale.is_next():
		return Building.stop_at(Finale.FIRST)
	if left.is_empty():
		var here: String = Building.stop_at(level).get("floor", "")
		left = stops.filter(func(stop: Dictionary) -> bool: return stop.floor != here)
	var by_floor: Dictionary[String, Array] = {}
	for stop: Dictionary in left:
		by_floor.get_or_add(stop.floor, []).append(stop)
	return by_floor[by_floor.keys().pick_random()].pick_random()


## The level somebody means by what they typed, or an empty dictionary.
static func find(typed: String) -> Dictionary:
	for stop: Dictionary in Building.levels():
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


## Levels fill rows of six from the bottom, as many as the panel has room for.
func _build_stops() -> void:
	var stops := Building.levels()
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
		var at := Vector3(APART + ((i % COLUMNS) - (COLUMNS - 1) / 2.0) * ACROSS, foot + floori(i / float(COLUMNS)) * step, 0.006)
		var button := _button(stop.label, "", at, small, func() -> void: _choose(stop), Vector3(ACROSS, minf(ACROSS, step), 0.02))
		button.name = "Stop%d" % level
		_numbers[level] = button.get_node(^"Label")
	var open := _button("", "Open doors", Vector3(APART - 0.07, 0.86, 0.006), 1.1, func() -> void: doors_wanted.emit(true))
	open.name = "OpenButton"
	_arrows(open, 1.0)
	var close := _button("", "Close doors", Vector3(APART + 0.07, 0.86, 0.006), 1.1, func() -> void: doors_wanted.emit(false))
	close.name = "CloseButton"
	_arrows(close, -1.0)


func _build_question() -> void:
	var x := -APART
	_plate(Vector3(x, 1.496, 0), Vector2(0.36, 0.532))
	_engrave("CHOOSE YOUR FLOOR", 0.017, Vector3(x, 1.725, 0.0075), "deco")
	part(Blocks.rounded_mesh(Vector3(0.3, 0.13, 0.008), 0.003, BRASS), Vector3(x, 1.63, 0.008))
	part(Blocks.box_mesh(Vector3(0.28, 0.11, 0.004), "#0b0908 r0.12"), Vector3(x, 1.63, 0.0115))
	_big = words("", 0.07, Vector3(x, 1.642, 0.0145), AMBER, "sign")
	_small = words("", 0.0125, Vector3(x, 1.59, 0.0145), AMBER, "sign")
	for label: Label3D in [_big, _small]:
		label.shaded = false
		label.visibility_range_end = 4.0
	var at := Vector3(x, 1.4, 0.006)
	var button := handle("Go to a new floor", Vector3(0.25, 0.25, 0.05), at, func(_player: Player) -> void:
		sound("button", at, -14.0)
		go_somewhere_new())
	button.name = "QuestionButton"
	_question = button
	var cap := pivot(Vector3.ZERO, button)
	cap.name = "Cap"
	var turned := pivot(Vector3.ZERO, cap)
	turned.rotation.x = PI / 2.0
	part(Shapes.lathe([Vector2(0.105, 0), Vector2(0.122, 0), Vector2(0.125, 0.005), Vector2(0.122, 0.013),
			Vector2(0.114, 0.0165), Vector2(0.108, 0.013), Vector2(0.105, 0.005)], Blocks.material(BRASS), 64), Vector3.ZERO, turned)
	part(Shapes.lathe([Vector2(0, 0.001), Vector2(0.1055, 0.001), Vector2(0.104, 0.009), Vector2(0.08, 0.0125),
			Vector2(0, 0.014)], Blocks.material(ONYX), 64), Vector3.ZERO, turned)
	_press_in(button, cap)
	var mark := words("?", 0.17, Vector3(0, 0, 0.0155), AMBER, "sign", cap)
	mark.name = "Label"
	mark.shaded = false
	mark.visibility_range_end = 5.0


func _plate(at: Vector3, size: Vector2, parent: Node3D = self) -> void:
	part(Blocks.rounded_mesh(Vector3(size.x + 0.012, size.y + 0.012, 0.006), 0.0028, BRASS), at + Vector3(0, 0, 0.001), parent)
	part(Blocks.rounded_mesh(Vector3(size.x, size.y, 0.008), 0.003, "#3a2c20 r0.34 m0.75"), at + Vector3(0, 0, 0.002), parent)


func _engrave(text: String, height: float, at: Vector3, font: String, parent: Node3D = self) -> void:
	words(text, height, at, Color("#d9b06a"), font, parent).visibility_range_end = 5.0


## `reach` is how large it is to the player's aim. Rows close together need it flat, or a row hides the one below.
func _button(text: String, prompt: String, at: Vector3, size: float, action: Callable, reach := REACH, parent: Node3D = self) -> Interactable:
	var button := handle(prompt, reach, at, func(_player: Player) -> void:
		sound("button", at, -14.0)
		action.call(), parent)
	var cap := pivot(Vector3.ZERO, button)
	cap.name = "Cap"
	cap.scale = Vector3.ONE * size
	cap.rotation.x = PI / 2.0
	part(ring_mesh(), Vector3.ZERO, cap)
	part(face_mesh(), Vector3.ZERO, cap)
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
