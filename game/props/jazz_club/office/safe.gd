class_name LullOfficeSafe
extends Prop
## The paneling behind Gus's chair, the fish on it, and the safe behind the fish.
## The combination is the keys on their board, the year on the license and the pounds of the
## fish: 31, 28, 19. A card in the "Combination" drawer has it as well.

const NUMBERS: Array[int] = [31, 28, 19]
const MARKS := 40
const MIDDLE := Vector3(0, 1.36, 0.34)
const WIDE := 0.44
const HIGH := 0.38

var swung := false
var is_open := false
var mark := 0

var _plaque: Node3D
var _door: Node3D
var _dial: Node3D
var _grip: Node3D
var _fish: Interactable
var _shut: Interactable
var _look: Interactable
var _station: PropStation
var _paper: Document
var _pins: Array[MeshInstance3D] = []
var _set: Array[int] = []
var _held := 0.0


func _ready() -> void:
	remember()
	_build_inside()
	_build_door()
	_build_fish()
	_station = station("Turn the dial", "[A] [D]  Turn      [Space]  Set the number      [Esc]  Step back", Vector3(WIDE, HIGH, 0.06), MIDDLE + Vector3(0, 0, 0.02), MIDDLE + Vector3(0.03, 0.08, 0.55), MIDDLE + Vector3(0.0, 0.01, 0))
	_station.field_of_view = 50.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_set.clear()
		_show_pins()
		set_process(true))
	_station.finished.connect(func() -> void: set_process(false))
	set_process(false)
	_show(true)


func _build_inside() -> void:
	var bottom := MIDDLE.y - HIGH / 2.0 + 0.012
	rounded(Vector3(0.2, 0.07, 0.15), 0.006, Vector3(-0.08, bottom + 0.036, 0.16), "#28443c r0.45 m0.3") # The cash box
	box(Vector3(0.05, 0.006, 0.02), Vector3(-0.08, bottom + 0.074, 0.16), "#b8924e r0.32 m0.9")
	words("PETTY.  VERY.", 0.016, Vector3(-0.08, bottom + 0.036, 0.2362), Color("ece2c6"), "sign")
	for i: int in 3: # Rolls of tickets
		var roll := cylinder(0.032, 0.026, Vector3(0.09 + (i % 2) * 0.062, bottom + 0.014 + (i / 2) * 0.027, 0.14 + 0.02 * (i % 2)), ["#d9694f r0.85", "#e8dfc6 r0.85", "#6f8fb0 r0.85"][i])
		roll.rotation.y = i
	_paper = LullOffice.page(self, "jazz_office/extra", MIDDLE + Vector3(-0.05, 0.032, -0.18), 0.08)
	var parts: Array = []
	for i: int in 41: # Every Tuesday's extra ticket, in a stack
		parts.append([Blocks.box_mesh(Vector3(0.05, 0.0011, 0.026), "#d9694f r0.85" if i % 2 else "#cf6249 r0.85"), Transform3D(Basis(Vector3.UP, 0.09 * sin(i * 2.1)), Vector3(0.14, MIDDLE.y + 0.0285 + i * 0.0012, 0.16))])
	part(LullAlley.joined(parts), Vector3.ZERO)
	_look = handle("Look in the safe", Vector3(0.4, 0.15, 0.1), Vector3(0, bottom + 0.075, 0.27), func(_by: Player) -> void:
		Captions.say(self, "A cash box, three rolls of tickets, and forty-one single ones, all numbered 113.", 5.0))


func _build_door() -> void:
	_door = pivot(MIDDLE + Vector3(-WIDE / 2.0, 0, 0))
	var middle := Vector3(WIDE / 2.0, 0, 0)
	rounded(Vector3(WIDE - 0.008, HIGH - 0.008, 0.05), 0.008, middle + Vector3(0, 0, -0.012), "#28443c r0.35 m0.4", _door)
	for edge: float in [-1.0, 1.0]:
		box(Vector3(WIDE - 0.07, 0.003, 0.002), middle + Vector3(0, edge * 0.155, 0.0138), "#b8924e r0.32 m0.9", _door)
		box(Vector3(0.003, HIGH - 0.07, 0.002), middle + Vector3(edge * 0.185, 0, 0.0138), "#b8924e r0.32 m0.9", _door)
		cylinder(0.011, 0.07, Vector3(0.0, edge * 0.12, 0.012), "#8a8a86 r0.35 m0.9", _door)
	words("HALLIDAY & SONS", 0.017, middle + Vector3(0, 0.128, 0.0142), Color("c8a45a"), "deco", _door)
	for i: int in 3:
		_pins.append(ball(0.006, middle + Vector3((i - 1) * 0.03, 0.1, 0.015), "#3a2a1a r0.4", _door))
	_dial = pivot(middle + Vector3(-0.045, -0.02, 0.014), _door)
	var turned := pivot(Vector3.ZERO, _dial)
	turned.rotation.x = PI / 2.0
	lathe([Vector2(0, 0.006), Vector2(0.078, 0.006), Vector2(0.084, 0.002), Vector2(0.084, 0)], Vector3.ZERO, "#141516 r0.35", turned).rotation.x = 0.0
	lathe([Vector2(0.034, 0.006), Vector2(0.03, 0.02), Vector2(0.016, 0.024), Vector2(0.015, 0.036), Vector2(0.0, 0.037)], Vector3.ZERO, "#c9c8c4 r0.25 m1", turned)
	for i: int in MARKS:
		var angle := TAU * i / MARKS
		var long := 0.012 if i % 5 == 0 else 0.006
		var tick := box(Vector3(0.0016 if i % 5 == 0 else 0.0009, long, 0.0005), Vector3(sin(angle), cos(angle), 0) * (0.08 - long / 2.0) + Vector3(0, 0, 0.0065), "#ece2c6 r0.6", _dial)
		tick.rotation.z = -angle
		if i % 5 == 0:
			var number := words(str(i), 0.0125, Vector3(sin(angle), cos(angle), 0) * 0.057 + Vector3(0, 0, 0.0068), Color("ece2c6"), "sign", _dial)
			number.rotation.z = -angle
	part(Shapes.prism(PackedVector2Array([Vector2(-0.007, 0.01), Vector2(0.007, 0.01), Vector2(0, -0.003)]), 0.003, Blocks.material("#d9694f r0.4")), middle + Vector3(-0.045, 0.069, 0.016), _door)
	_grip = pivot(middle + Vector3(0.115, -0.02, 0.02), _door)
	cylinder(0.014, 0.03, Vector3.ZERO, "#c9c8c4 r0.25 m1", _grip).rotation.x = PI / 2.0
	rounded(Vector3(0.018, 0.09, 0.014), 0.006, Vector3(0, -0.035, 0.02), "#c9c8c4 r0.25 m1", _grip)
	_shut = handle("Close the safe", Vector3(WIDE, HIGH, 0.07), middle, func(_by: Player) -> void:
		is_open = false
		sound("jazz_office_door", MIDDLE, -8.0, 1.2)
		_show(false), _door)


func _build_fish() -> void:
	_plaque = pivot(MIDDLE + Vector3(-0.47, 0.03, 0.03))
	var middle := Vector3(0.47, 0, 0)
	var outline := PackedVector2Array()
	for i: int in 40: # A board with rounded ends
		var angle := TAU * i / 40.0
		outline.append(Vector2(signf(cos(angle)) * pow(absf(cos(angle)), 0.45) * 0.47, signf(sin(angle)) * pow(absf(sin(angle)), 0.6) * 0.235))
	part(Shapes.prism(outline, 0.022, Blocks.material("#4a2a18 r0.4")), middle + Vector3(0, 0, 0.0), _plaque)
	var trout := pivot(middle + Vector3(0, 0.02, 0.06), _plaque)
	trout.scale = Vector3.ONE * 1.06
	LullOfficeFish.build(trout)
	box(Vector3(0.3, 0.044, 0.003), middle + Vector3(0, -0.17, 0.0125), "#b8924e r0.32 m0.9", _plaque)
	words("19 LBS.", 0.024, middle + Vector3(0, -0.163, 0.0145), Color("2a1c10"), "deco", _plaque)
	words("LAKE MIRABEL, 1931. HE SAYS 22.", 0.0085, middle + Vector3(0, -0.184, 0.0145), Color("2a1c10"), "sign", _plaque)
	_fish = handle("", Vector3(0.94, 0.47, 0.14), middle + Vector3(0, 0, 0.05), func(_by: Player) -> void:
		swung = not swung
		sound("jazz_office_bolt", MIDDLE, -14.0, 0.8)
		_show(false), _plaque)


func _show(instant: bool) -> void:
	_fish.prompt = "Swing the fish back" if swung else "Look behind the fish"
	(_fish.get_child(0) as CollisionShape3D).position.z = 0.0
	LullOffice.allow(_station, swung and not is_open)
	LullOffice.allow(_shut, swung and is_open)
	LullOffice.allow(_look, swung and is_open)
	LullOffice.allow(_paper, swung and is_open)
	_paper.visible = swung and is_open
	var fish := -1.95 if swung else 0.0
	var door := -1.7 if is_open and swung else 0.0
	if instant:
		_plaque.rotation.y = fish
		_door.rotation.y = door
	else:
		var move := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		move.tween_property(_plaque, ^"rotation:y", fish, 0.9)
		move.tween_property(_door, ^"rotation:y", door, 0.9)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"left"):
		turn(-1)
		_held = 0.35
	elif event.is_action_pressed(&"right"):
		turn(1)
		_held = 0.35
	elif event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		turn(1 if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_WHEEL_UP else -1)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		set_number()


func _process(delta: float) -> void:
	var way := roundi(_station.stick().x)
	if way == 0:
		return
	_held -= delta
	if _held <= 0.0:
		_held = 0.07
		turn(way)


func turn(by: int) -> void:
	mark = posmod(mark + by, MARKS)
	create_tween().tween_property(_dial, ^"rotation:z", _dial.rotation.z + wrapf(mark * TAU / MARKS - _dial.rotation.z, -PI, PI), 0.05)
	var right := _set.size() < 3 and mark == NUMBERS[_set.size()]
	sound("jazz_office_tumbler", MIDDLE, -7.0 if right else -13.0, 0.7 if right else 1.1)
	_station.say_hint("%d      [A] [D]  Turn      [Space]  Set      [Esc]  Step back" % mark)


func set_number() -> void:
	if _set.size() >= 3 or is_open:
		return
	_set.append(mark)
	_show_pins()
	sound("jazz_office_click", MIDDLE, -8.0, 0.8)
	if _set.size() < 3:
		return
	if _set == NUMBERS:
		_unlock()
		return
	await get_tree().create_timer(0.6, false).timeout
	_set.clear()
	_show_pins()
	sound("jazz_office_click", MIDDLE, -8.0, 0.55)
	Captions.say(self, "Nothing. Three numbers: something counted, something dated, something weighed.", 4.0)


func _show_pins() -> void:
	for i: int in 3:
		_pins[i].material_override = Blocks.material("#ffcf7a g1.2" if i < _set.size() else "#3a2a1a r0.4")


func _unlock() -> void:
	is_open = true
	fact("jazz_office_safe")
	create_tween().tween_property(_grip, ^"rotation:z", 1.3, 0.35)
	sound("jazz_office_bolt", MIDDLE, -4.0)
	await get_tree().create_timer(0.7, false).timeout
	if is_inside_tree():
		_station.leave()
		sound("jazz_office_door", MIDDLE, -6.0)
		_show(false)


func capture() -> Variant:
	return [swung, is_open]


func restore(state: Variant) -> void:
	swung = bool(state[0])
	is_open = bool(state[1])
	_show(true)
