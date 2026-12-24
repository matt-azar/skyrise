class_name HauntedStudySafe
extends HauntedProp
## Adelaide's strongbox. Its three numbers are on the study's walls, on one of
## her cylinders, and above it for whoever has a lantern. The dial also drops
## lower on the right number, for a patient ear.

const NUMBERS: Array[int] = [17, 31, 65]
const MARKS := 100
const CENTER := Vector3(0, 0.6, 0.27)
const GREEN := "#1c2a24 r0.4 m0.5"

var is_open := false
var has_deed := true
var mark := 0

var _door: Node3D
var _dial: Node3D
var _wheel: Node3D
var _station: PropStation
var _shut: Interactable
var _take: Interactable
var _deed: Node3D
var _papers: Array[Document] = []
var _pins: Array[MeshInstance3D] = []
var _set: Array[int] = []
var _held := 0.0


func _ready() -> void:
	remember()
	_build_door()
	for paper: Array in [["haunted_study/whoever", Vector3(-0.09, 0.655, 0.08), 0.1], ["haunted_study/receipt", Vector3(0.14, 0.655, 0.1), -0.16]]:
		var sheet := Document.new()
		sheet.name = "Paper%d" % _papers.size()
		sheet.text = paper[0]
		sheet.position = paper[1]
		sheet.rotation.y = paper[2]
		add_child(sheet)
		_papers.append(sheet)
	_deed = pivot(Vector3(0, 0.37, 0.1))
	_roll(_deed)
	_take = handle("Take the deed", Vector3(0.34, 0.12, 0.14), Vector3(0, 0.37, 0.12), _on_take)
	_station = station("Turn the dial", "[A] [D]  Turn      [Space]  Set the number      [Esc]  Step back", Vector3(0.56, 0.7, 0.06), CENTER + Vector3(0, 0, 0.05), CENTER + Vector3(0, 0.12, 0.6), CENTER + Vector3(0, 0.02, 0))
	_station.field_of_view = 52.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_set.clear()
		_show_pins()
		set_process(true))
	_station.finished.connect(func() -> void: set_process(false))
	set_process(false)
	_apply(true)


func capture() -> Variant:
	return [is_open, has_deed]


func restore(state: Variant) -> void:
	is_open = bool(state[0])
	has_deed = bool(state[1])
	_apply(true)


func _build_door() -> void:
	_door = pivot(CENTER + Vector3(-0.27, 0, 0))
	var middle := Vector3(0.27, 0, 0)
	rounded(Vector3(0.54, 0.7, 0.06), 0.012, middle, GREEN, _door)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.44, 0.004, 0.002), middle + Vector3(0, side * 0.3, 0.031), "haunted_brass", _door)
		box(Vector3(0.004, 0.6, 0.002), middle + Vector3(side * 0.22, 0, 0.031), "haunted_brass", _door)
	words("MERROW & DAUGHTER", 0.026, middle + Vector3(0, 0.255, 0.0325), Color("c8a45a"), "deco", _door)
	for i: int in 3:
		_pins.append(ball(0.009, middle + Vector3((i - 1) * 0.045, 0.205, 0.033), "#3a2a1a r0.4", _door))
	_dial = pivot(middle + Vector3(0, 0.03, 0.032), _door)
	var turned := pivot(Vector3.ZERO, _dial)
	turned.rotation.x = PI / 2.0
	lathe([Vector2(0.13, 0.0), Vector2(0.127, 0.004), Vector2(0.0, 0.004)], Vector3.ZERO, "#151617 r0.4", turned)
	lathe([Vector2(0.05, 0.004), Vector2(0.045, 0.02), Vector2(0.022, 0.024), Vector2(0.02, 0.045), Vector2(0.0, 0.047)], Vector3.ZERO, "haunted_brass", turned)
	for i: int in MARKS:
		var angle := TAU * i / MARKS
		var long := 0.016 if i % 5 == 0 else 0.008
		var tick := box(Vector3(0.002 if i % 5 == 0 else 0.001, long, 0.0006), Vector3(sin(angle), cos(angle), 0) * (0.124 - long / 2.0) + Vector3(0, 0, 0.0045), "#e8dcb8 r0.6", _dial)
		tick.rotation.z = -angle
		tick.visibility_range_end = 4.0
		if i % 10 == 0:
			var number := words(str(i), 0.0165, Vector3(sin(angle), cos(angle), 0) * 0.09 + Vector3(0, 0, 0.0048), Color("e8dcb8"), "sign", _dial)
			number.rotation.z = -angle
			number.visibility_range_end = 4.0
	part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.009, 0.014), Vector2(0.009, 0.014), Vector2(0, -0.004)]), 0.004, Blocks.material("haunted_brass")), middle + Vector3(0, 0.17, 0.032), _door)
	_wheel = pivot(middle + Vector3(0, -0.2, 0.032), _door) # Three spokes with ball ends.
	for i: int in 3:
		var way := Vector3(sin(i * TAU / 3.0), cos(i * TAU / 3.0), 0)
		tube([Vector3(0, 0, 0.03), Vector3(way.x * 0.07, way.y * 0.07, 0.035)], 0.006, "haunted_brass", _wheel)
		ball(0.012, Vector3(way.x * 0.074, way.y * 0.074, 0.035), "haunted_brass", _wheel)
	cylinder(0.018, 0.045, Vector3(0, 0, 0.02), "haunted_brass", _wheel).rotation.x = PI / 2.0
	_shut = handle("Close the strongbox", Vector3(0.54, 0.7, 0.07), middle, func(_player: Player) -> void:
		is_open = false
		sound("penthouse_study_vault", CENTER, -8.0, 1.2)
		_apply(), _door)


static func _roll(parent: Node3D) -> void:
	var paper := Blocks.material("#e6dab6 r0.95")
	var roll := Blocks.add_mesh(parent, "Roll", HauntedShapes.lathe(PackedVector2Array([Vector2(0.012, 0), Vector2(0.024, 0), Vector2(0.024, 0.28), Vector2(0.012, 0.28)]), paper, 18), Vector3(-0.14, 0, 0))
	roll.rotation.z = -PI / 2.0
	var ribbon := Blocks.add_mesh(parent, "Ribbon", HauntedShapes.lathe(PackedVector2Array([Vector2(0.0245, 0), Vector2(0.0255, 0.012), Vector2(0.0245, 0.024)]), Blocks.material("#7a2030 r0.6"), 18), Vector3(-0.012, 0, 0))
	ribbon.rotation.z = -PI / 2.0


func _on_take(player: Player) -> void:
	has_deed = false
	_apply(true)
	var deed := Held.new(&"haunted_deed", "Unsigned deed", Vector3(0.28, 0.05, 0.05))
	_roll(deed)
	deed.verb = "Unroll"
	deed.on_use = func(by: Player) -> void:
		sound("page", Vector3.ZERO, -8.0)
		Captions.say(by, "Deed of sale. The seller's line is empty. Under it, in ink: \"Dry. Would burn nicely.\"", 5.0)
	Hands.of(player).take(deed)
	sound("page", Vector3(0, 0.4, 0.1), -8.0, 0.9)


func _apply(instant := false) -> void:
	_station.enabled = not is_open
	_station.collision_layer = Interactable.LAYER if not is_open else 0
	_shut.enabled = is_open
	_shut.collision_layer = Interactable.LAYER if is_open else 0
	_deed.visible = has_deed and is_open
	_take.enabled = is_open and has_deed
	_take.collision_layer = Interactable.LAYER if _take.enabled else 0
	for paper: Document in _papers:
		paper.visible = is_open
		paper.enabled = is_open
		paper.collision_layer = Interactable.LAYER if is_open else 0
	var turned := -1.95 if is_open else 0.0
	if instant:
		_door.rotation.y = turned
	else:
		create_tween().tween_property(_door, ^"rotation:y", turned, 1.3).set_trans(Tween.TRANS_SINE)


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
		_held = 0.055
		turn(way)


func turn(by: int) -> void:
	mark = posmod(mark + by, MARKS)
	create_tween().tween_property(_dial, ^"rotation:z", _dial.rotation.z + wrapf(mark * TAU / MARKS - _dial.rotation.z, -PI, PI), 0.045)
	var right := _set.size() < 3 and mark == NUMBERS[_set.size()]
	sound("penthouse_study_tumbler", CENTER + Vector3(0, 0, 0.06), -8.0 if right else -14.0, 0.6 if right else 1.15)
	_station.say_hint("%d      [A] [D]  Turn      [Space]  Set      [Esc]  Step back" % mark)


func set_number() -> void:
	if _set.size() >= 3 or is_open:
		return
	_set.append(mark)
	_show_pins()
	sound("breaker", CENTER, -12.0, 1.2)
	if _set.size() < 3:
		return
	if _set == NUMBERS:
		_unlock()
		return
	await get_tree().create_timer(0.6, false).timeout
	_set.clear()
	_show_pins()
	sound("breaker", CENTER, -8.0, 0.6)


func _show_pins() -> void:
	for i: int in 3:
		_pins[i].material_override = Blocks.material("#ffcf7a g1.2" if i < _set.size() else "#3a2a1a r0.4")


func _unlock() -> void:
	is_open = true
	fact("haunted_study_safe")
	HauntedStudy.tell(self, &"study_safe")
	create_tween().tween_property(_wheel, ^"rotation:z", -TAU, 0.8).as_relative()
	sound("penthouse_study_vault", CENTER, -4.0)
	await get_tree().create_timer(0.9, false).timeout
	if is_inside_tree():
		_station.leave()
		_apply()
