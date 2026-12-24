class_name WhiteRoomCapsulePanel
extends Node3D
## The capsule's instruments. It draws what the capsule tells it to and reports
## which control was used.

signal used(control: StringName)

const FACE := "#59645d r0.7"
const INK := Color(0.93, 0.92, 0.84)
const GLOW := Color(0.98, 0.76, 0.36)

var controls: Dictionary[StringName, Interactable] = {}

var _lit: Dictionary[StringName, MeshInstance3D] = {}
var _needles: Dictionary[StringName, Node3D] = {}
var _clock: Label3D
var _radio: Label3D
var _marker: Node3D
var _contacts: Label3D
var _blip: MeshInstance3D
var _lever: Node3D
var _crank: Node3D
var _prop: Prop


func build(prop: Prop) -> void:
	_prop = prop
	var eye := Vector3(0, 1.54, -0.2)
	var main := _board(Vector3(0, 1.1, 0.52), eye, Vector2(0.92, 0.36))
	_gauge(main, &"air", "AIR", Vector2(-0.355, 0.075), [0.0, 0.35, 1.0])
	_gauge(main, &"battery", "BATTERY", Vector2(-0.175, 0.075), [0.0, 0.2, 1.0])
	_screen(main, Vector2(0.175, 0.07), Vector2(0.46, 0.1))
	_print(main, "ELAPSED", 0.017, Vector2(0.175, 0.148))
	_clock = _print(main, "", 0.036, Vector2(0.175, 0.07), GLOW, "terminal")
	var column := 0
	for row: Array in [[&"cabin", "CABIN LAMP", "Cabin lamp"], [&"flood", "FLOODLAMPS", "Floodlamps"], [&"air_up", "AIR IN", "Let air in"], [&"air_down", "AIR OUT", "Let air out"], [&"check", "CHECKLIST", "Checklist"], [&"help", "HELP", "Ask for help"], [&"sing", "ENTERTAINMENT", "Entertainment"]]:
		_button(main, row[0], row[1], row[2], Vector2(-0.39 + column * 0.13, -0.075))
		column += 1
	var right := _board(Vector3(-0.58, 1.16, 0.22), eye, Vector2(0.32, 0.26))
	_screen(right, Vector2(0, 0.055), Vector2(0.27, 0.085))
	_radio = _print(right, "", 0.024, Vector2(0, 0.075), GLOW, "terminal")
	_marker = Node3D.new()
	right.add_child(_marker)
	_prop.box(Vector3(0.004, 0.022, 0.002), Vector3(0, 0.037, 0.012), "#ff6a3a g2", _marker)
	for i: int in 9:
		_prop.box(Vector3(0.0015, 0.012, 0.002), Vector3(-0.112 + i * 0.028, 0.037, 0.011), "#f0c070 g1", right)
	_button(right, &"radio", "RADIO", "Radio", Vector2(-0.1, -0.05))
	_button(right, &"tune_down", "LOWER", "Tune lower", Vector2(0.01, -0.05))
	_button(right, &"tune_up", "HIGHER", "Tune higher", Vector2(0.1, -0.05))
	var far := _board(Vector3(-0.66, 1.56, 0.24), eye, Vector2(0.27, 0.32))
	_print(far, "TRANSPONDER", 0.015, Vector2(0, 0.142))
	_scope(far)
	_contacts = _print(far, "", 0.017, Vector2(0, -0.075), Color(0.6, 0.95, 0.72), "terminal")
	_button(far, &"ask", "ASK", "Ask who is near", Vector2(0, -0.12), 0.6)
	var left := _board(Vector3(0.6, 1.2, 0.42), eye, Vector2(0.17, 0.42))
	_print(left, "HATCH", 0.018, Vector2(0, 0.185))
	_lever = Node3D.new()
	_lever.position = Vector3(0, 0.09, 0.01)
	left.add_child(_lever)
	_prop.box(Vector3(0.018, 0.1, 0.014), Vector3(0, 0.05, 0.03), "#a3a69f r0.45 m0.25", _lever)
	_prop.ball(0.022, Vector3(0, 0.1, 0.03), "#b8762a r0.4", _lever)
	_control(left, &"hatch", "Open the hatch", Vector3(0.12, 0.2, 0.08), Vector3(0, 0.1, 0.03))
	_print(left, "BATTERY", 0.016, Vector2(0, -0.028))
	_crank = Node3D.new()
	_crank.position = Vector3(0, -0.12, 0.02)
	left.add_child(_crank)
	_prop.box(Vector3(0.016, 0.075, 0.01), Vector3(0, 0.03, 0.012), "#a3a69f r0.45 m0.25", _crank)
	_prop.ball(0.016, Vector3(0, 0.062, 0.028), "#b8762a r0.4", _crank)
	_prop.ball(0.016, Vector3(0, 0, 0.01), "#a3a69f r0.45 m0.25", _crank)
	_control(left, &"wind", "Wind the battery", Vector3(0.15, 0.15, 0.06), Vector3(0, -0.12, 0.03))


func light(id: StringName, on: bool) -> void:
	_lit[id].material_override = Blocks.material("#ffd58a g1.6") if on else null


## 0 at the left end of a gauge and 1 at the right.
func point(id: StringName, share: float) -> void:
	_needles[id].rotation.z = lerpf(2.2, -2.2, clampf(share, 0.0, 1.0))


func show_clock(text: String) -> void:
	_clock.text = text


func show_radio(text: String, share: float) -> void:
	_radio.text = text
	_marker.position.x = lerpf(-0.112, 0.112, share)


func show_contacts(text: String) -> void:
	_contacts.text = text


func pulse(share: float) -> void:
	_blip.scale = Vector3.ONE * lerpf(1.0, 3.4, share)


func pull_lever(open: bool) -> void:
	create_tween().tween_property(_lever, "rotation:x", 1.1 if open else 0.0, 0.3)


func turn_crank() -> void:
	create_tween().tween_property(_crank, "rotation:z", _crank.rotation.z - TAU * 2.0, 1.0)


func _board(at: Vector3, eye: Vector3, size: Vector2) -> Node3D:
	var board := Node3D.new()
	add_child(board)
	board.transform = Transform3D(Basis.looking_at(at - eye), at)
	_prop.rounded(Vector3(size.x, size.y, 0.05), 0.012, Vector3(0, 0, -0.026), FACE, board)
	_prop.box(Vector3(size.x - 0.05, size.y - 0.05, 0.06), Vector3(0, 0, -0.07), "#2b2f2e r0.6", board)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			_prop.ball(0.0045, Vector3(x * (size.x / 2.0 - 0.012), y * (size.y / 2.0 - 0.012), 0), "#a3a69f r0.45 m0.25", board)
	return board


func _print(board: Node3D, text: String, height: float, at: Vector2, color := INK, font := "sign") -> Label3D:
	var label := _prop.words(text, height, Vector3(at.x, at.y, 0.012 if font == "terminal" else 0.002), color, font, board)
	label.visibility_range_end = 6.0
	return label


func _screen(board: Node3D, at: Vector2, size: Vector2) -> void:
	_prop.rounded(Vector3(size.x + 0.02, size.y + 0.02, 0.014), 0.006, Vector3(at.x, at.y, 0), "#2b2f2e r0.5", board)
	_prop.box(Vector3(size.x, size.y, 0.004), Vector3(at.x, at.y, 0.007), "#0b120e r0.15", board)


func _scope(board: Node3D) -> void:
	var middle := Vector2(0, 0.035)
	_screen(board, middle, Vector2(0.18, 0.17))
	for radius: float in [0.028, 0.054, 0.078]:
		var path: Array[Vector3] = []
		for i: int in 33:
			path.append(Vector3(middle.x + cos(TAU * i / 32.0) * radius, middle.y + sin(TAU * i / 32.0) * radius, 0.01))
		_prop.tube(path, 0.0008, "#2f8a55 g0.8", board)
	_prop.box(Vector3(0.156, 0.0012, 0.001), Vector3(middle.x, middle.y, 0.01), "#2f8a55 g0.8", board)
	_prop.box(Vector3(0.0012, 0.156, 0.001), Vector3(middle.x, middle.y, 0.01), "#2f8a55 g0.8", board)
	_blip = _prop.ball(0.005, Vector3(middle.x, middle.y, 0.012), "#b8ffd0 g3", board)


func _gauge(board: Node3D, id: StringName, title: String, at: Vector2, marks: Array[float]) -> void:
	var middle := Vector3(at.x, at.y, 0.0)
	var level := Basis(Vector3.RIGHT, PI / 2.0)
	var ring := _prop.lathe([Vector2(0.066, 0.0), Vector2(0.066, 0.012), Vector2(0.06, 0.016), Vector2(0.056, 0.012), Vector2(0.056, 0.004), Vector2(0.0, 0.004)], middle, "#2b2f2e r0.5", board)
	ring.basis = level
	var face := _prop.lathe([Vector2(0.056, 0.005), Vector2(0.0, 0.0051)], middle, "#efe9d6 r0.6 g0.25", board)
	face.basis = level
	for i: int in 11:
		var turn := lerpf(2.2, -2.2, i / 10.0)
		var tick := _prop.box(Vector3(0.0022, 0.011 if i % 5 == 0 else 0.007, 0.001), middle + Basis(Vector3.BACK, turn) * Vector3(0, 0.047, 0) + Vector3(0, 0, 0.0057), "#c0502a r0.6" if i / 10.0 <= marks[1] else "#2a2c2a r0.6", board)
		tick.rotation.z = turn
	var label := _print(board, title, 0.0135, at + Vector2(0, -0.032), Color(0.2, 0.2, 0.18))
	label.position.z = 0.0065
	var needle := Node3D.new()
	needle.position = middle + Vector3(0, 0, 0.008)
	board.add_child(needle)
	_prop.box(Vector3(0.003, 0.05, 0.0015), Vector3(0, 0.017, 0), "#a8321e r0.5", needle)
	_prop.ball(0.005, Vector3.ZERO, "#2a2c2a r0.5", needle)
	_needles[id] = needle


func _button(board: Node3D, id: StringName, title: String, prompt: String, at: Vector2, size := 1.0) -> void:
	_prop.rounded(Vector3(0.062, 0.05 * size, 0.012), 0.005, Vector3(at.x, at.y, 0.001), "#2b2f2e r0.6", board)
	var cap := _prop.rounded(Vector3(0.048, 0.036 * size, 0.022), 0.006, Vector3(at.x, at.y, 0.006), "#d9d3bd r0.5", board)
	_lit[id] = cap
	if size == 1.0:
		_print(board, title, 0.0145, at + Vector2(0, -0.038))
	_control(board, id, prompt, Vector3(0.086, 0.09 * size, 0.05), Vector3(at.x, at.y - 0.01 * size, 0.01))
	controls[id].used.connect(func(_player: Player) -> void:
		cap.position.z = 0.0
		create_tween().tween_property(cap, "position:z", 0.006, 0.2))


func _control(board: Node3D, id: StringName, prompt: String, size: Vector3, at: Vector3) -> void:
	controls[id] = _prop.handle(prompt, size, at, func(_player: Player) -> void: used.emit(id), board)
