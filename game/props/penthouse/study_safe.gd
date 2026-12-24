extends Prop
## A safe behind a painting. The dial goes to the hour, then the minutes, then
## however many are left. It clicks a little lower on the right number, so a
## patient ear can open it too.

const City := preload("res://game/props/penthouse/study_kept_city.gd")
const NUMBERS: Array[int] = [9, 40, 1]
const MARKS := 60
const CENTER := Vector3(0, 1.5, 0.2)

var is_open := false
var aside := false
var mark := 0

var _painting: Node3D
var _painting_handle: Interactable
var _door: Node3D
var _dial: Node3D
var _station: PropStation
var _shut: Interactable
var _take: Interactable
var _city: Node3D
var _pins: Array[MeshInstance3D] = []
var _set: Array[int] = []
var _held := 0.0
var _way := 0


func _ready() -> void:
	remember()
	_build_painting()
	_build_door()
	_city = City.build(self)
	_city.position = CENTER + Vector3(0, -0.215, -0.13)
	var glow := lamp(CENTER + Vector3(0, 0.05, -0.02), Color("ffcf8a"), 0.35, 1.0)
	glow.name = "Glow"
	_take = handle("Take the little city", Vector3(0.22, 0.26, 0.2), CENTER + Vector3(0, -0.1, -0.08), _on_take)
	_station = station("Turn the dial", "[A] [D]  Turn      [Space]  Set the number      [Esc]  Step back", Vector3(0.44, 0.44, 0.05), CENTER + Vector3(0, 0, 0.045), CENTER + Vector3(0, 0.03, 0.42), CENTER)
	_station.field_of_view = 60.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_set.clear()
		_show_pins()
		set_process(true))
	_station.finished.connect(func() -> void: set_process(false))
	set_process(false)
	_apply(true)


func capture() -> Variant:
	return [aside, is_open]


func restore(state: Variant) -> void:
	aside = bool(state[0])
	is_open = bool(state[1])
	_apply(true)


func _build_painting() -> void:
	_painting = pivot(CENTER + Vector3(-0.45, 0, 0.075))
	var middle := Vector3(0.45, 0, 0)
	box(Vector3(0.8, 0.9, 0.012), middle, "pent_walnut", _painting)
	for side: float in [-1.0, 1.0]:
		for step: int in 3:
			var out := 0.018 * step
			rounded(Vector3(0.022, 0.99 - out * 2.0, 0.028 - step * 0.006), 0.004, middle + Vector3(side * (0.434 - out), 0, 0.01), "pent_brass" if step == 1 else "pent_walnut", _painting)
			rounded(Vector3(0.89 - out * 2.0, 0.022, 0.028 - step * 0.006), 0.004, middle + Vector3(0, side * (0.484 - out), 0.01), "pent_brass" if step == 1 else "pent_walnut", _painting)
	var canvas := StandardMaterial3D.new()
	canvas.albedo_texture = load("res://art/textures/penthouse_tower_painting/color.jpg") as Texture2D
	canvas.roughness = 0.55
	var quad := QuadMesh.new()
	quad.size = Vector2(0.8, 0.9)
	quad.material = canvas
	part(quad, middle + Vector3(0, 0, 0.0075), _painting)
	_painting_handle = handle("", Vector3(0.88, 0.98, 0.05), middle, func(_player: Player) -> void:
		aside = not aside
		if not aside and is_open:
			is_open = false
		sound("door_open", CENTER, -16.0, 1.6)
		_apply(), _painting)


func _build_door() -> void:
	var steel := "#4a4f50 r0.35 m0.85"
	_door = pivot(CENTER + Vector3(-0.23, 0, 0.012))
	var middle := Vector3(0.23, 0, 0)
	rounded(Vector3(0.45, 0.45, 0.045), 0.012, middle, steel, _door)
	rounded(Vector3(0.37, 0.37, 0.01), 0.004, middle + Vector3(0, 0, 0.022), "#2b3231 r0.4 m0.6", _door)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var bolt := cylinder(0.011, 0.008, middle + Vector3(corner.x * 0.2, corner.y * 0.2, 0.024), "pent_brass", _door)
		bolt.rotation.x = PI / 2.0
	words("HALLAM", 0.026, middle + Vector3(0, 0.152, 0.0285), Color("d9b468"), "deco", _door)
	for i: int in 3:
		_pins.append(ball(0.0085, middle + Vector3((i - 1) * 0.04, -0.152, 0.03), "#3a2a1a r0.4", _door))
	_dial = pivot(middle + Vector3(0, 0, 0.03), _door)
	var turned := pivot(Vector3.ZERO, _dial)
	turned.rotation.x = PI / 2.0
	lathe([Vector2(0.115, 0.0), Vector2(0.112, 0.004), Vector2(0.0, 0.004)], Vector3.ZERO, "#151617 r0.4", turned)
	lathe([Vector2(0.05, 0.004), Vector2(0.045, 0.02), Vector2(0.022, 0.024), Vector2(0.02, 0.045), Vector2(0.0, 0.047)], Vector3.ZERO, "pent_brass", turned)
	for i: int in MARKS:
		var angle := TAU * i / MARKS
		var long := 0.016 if i % 5 == 0 else 0.009
		var tick := box(Vector3(0.0022 if i % 5 == 0 else 0.0012, long, 0.0006), Vector3(sin(angle), cos(angle), 0) * (0.109 - long / 2.0) + Vector3(0, 0, 0.0045), "#e8dcb8 r0.6", _dial)
		tick.rotation.z = -angle
		tick.visibility_range_end = 5.0
		if i % 5 == 0:
			var number := words(str(i), 0.0135, Vector3(sin(angle), cos(angle), 0) * 0.079 + Vector3(0, 0, 0.0048), Color("e8dcb8"), "sign", _dial)
			number.rotation.z = -angle
			number.visibility_range_end = 4.0
	var pointer := prism_mark()
	pointer.position = middle + Vector3(0, 0.124, 0.029)
	_door.add_child(pointer)
	_shut = handle("Close the safe", Vector3(0.45, 0.45, 0.05), middle, func(_player: Player) -> void:
		is_open = false
		sound("penthouse_study_vault", CENTER, -8.0, 1.3)
		_apply(), _door)


func prism_mark() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = Shapes.prism(PackedVector2Array([Vector2(-0.008, 0.013), Vector2(0.008, 0.013), Vector2(0, -0.004)]), 0.004, Blocks.material("pent_brass"))
	return node


func _apply(instant := false) -> void:
	_painting_handle.prompt = "Put the painting back" if aside else "Swing the painting aside"
	_station.enabled = aside and not is_open
	_station.collision_layer = Interactable.LAYER if _station.enabled else 0
	_shut.enabled = is_open
	_shut.collision_layer = Interactable.LAYER if is_open else 0
	_take.enabled = is_open and _city.visible
	_take.collision_layer = Interactable.LAYER if _take.enabled else 0
	(get_node(^"Glow") as OmniLight3D).visible = is_open and _city.visible
	var turns: Array[Array] = [[_painting, -2.0 if aside else 0.0, 0.7], [_door, -1.75 if is_open else 0.0, 1.1]]
	for turn: Array in turns:
		var node := turn[0] as Node3D
		if instant:
			node.rotation.y = turn[1]
		elif not is_equal_approx(node.rotation.y, turn[1]):
			create_tween().tween_property(node, "rotation:y", turn[1], turn[2]).set_trans(Tween.TRANS_SINE)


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
	_way = roundi(_station.stick().x)
	if _way == 0:
		return
	_held -= delta
	if _held <= 0.0:
		_held = 0.07
		turn(_way)


func turn(step: int) -> void:
	mark = posmod(mark + step, MARKS)
	# The number at the top is the one under the mark, so the dial turns the other way.
	create_tween().tween_property(_dial, "rotation:z", _dial.rotation.z + wrapf(mark * TAU / MARKS - _dial.rotation.z, -PI, PI), 0.05)
	var right := _set.size() < 3 and mark == NUMBERS[_set.size()]
	sound("penthouse_study_tumbler", CENTER + Vector3(0, 0, 0.06), -9.0 if right else -13.0, 0.72 if right else 1.15)


func set_number() -> void:
	if _set.size() >= 3 or is_open:
		return
	_set.append(mark)
	_show_pins()
	sound("breaker", CENTER, -12.0, 1.2)
	if _set.size() < 3:
		return
	if _set == NUMBERS:
		_open()
		return
	await get_tree().create_timer(0.5, false).timeout
	_set.clear()
	_show_pins()
	sound("breaker", CENTER, -8.0, 0.6)


func _show_pins() -> void:
	for i: int in 3:
		_pins[i].material_override = Blocks.material("#ffcf7a g1.2" if i < _set.size() else "#3a2a1a r0.4")


func _open() -> void:
	is_open = true
	sound("penthouse_study_vault", CENTER, -4.0)
	Facts.put("penthouse.safe_open")
	await get_tree().create_timer(0.4, false).timeout
	if not is_inside_tree():
		return
	_station.leave()
	_apply()


func _on_take(player: Player) -> void:
	_city.hide()
	_apply()
	Hands.of(player).take(City.Kept.new())
