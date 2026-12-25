extends Prop
## Miss Crane's typewriter. It types whatever the player types.

const LINES := 5
const ACROSS := 30
const LETTER := 0.0066

var lines: PackedStringArray = [""]

var _station: PropStation
var _carriage: Node3D
var _sheet: Label3D
var _paper: Node3D
var _keys: MeshInstance3D


func _ready() -> void:
	remember()
	var body: Array = [[LabFrontKit.soft(Vector3(0.36, 0.08, 0.32), 0.02, "#54584f r0.45"), LabFrontKit.at(0, 0.055, 0)],
		[LabFrontKit.soft(Vector3(0.34, 0.1, 0.13), 0.025, "#54584f r0.45"), LabFrontKit.at(0, 0.115, -0.07)],
		[Blocks.box_mesh(Vector3(0.12, 0.018, 0.002), "#b9bcbd r0.3 m0.9"), LabFrontKit.at(0, 0.125, -0.004)]]
	for x: float in [-0.15, 0.15]:
		body.append([Blocks.cylinder_mesh(Vector3(0.03, 0.016, 0.03), "#1a1a1b r0.9"), LabFrontKit.at(x, 0.008, 0.12)])
		body.append([Blocks.cylinder_mesh(Vector3(0.03, 0.016, 0.03), "#1a1a1b r0.9"), LabFrontKit.at(x, 0.008, -0.12)])
	part(LabFrontKit.join(body), Vector3.ZERO)
	var keys: Array = [[LabFrontKit.soft(Vector3(0.17, 0.008, 0.013), 0.003, "#d9d3bf r0.5"), LabFrontKit.at(0, 0.099, 0.147)]]
	for row: int in 4:
		for i: int in 11:
			keys.append([Shapes.lathe(PackedVector2Array([Vector2(0.0073, -0.003), Vector2(0.0073, 0.002), Vector2(0.006, 0.003), Vector2(0, 0.003)]), Blocks.material("#d9d3bf r0.5"), 10), LabFrontKit.at(-0.125 + i * 0.0225 + row * 0.006, 0.12 - row * 0.006, 0.045 + row * 0.0235, Vector3(0.2, 0, 0))])
	_keys = part(LabFrontKit.join(keys), Vector3.ZERO)
	for row: int in 3:
		var letters: String = ["QWERTYUIOP", "ASDFGHJKL;", "ZXCVBNM,./"][row]
		var label := words(" ".join(letters.split("")), 0.0125, Vector3(-0.005 + row * 0.006, 0.1188 - row * 0.006, 0.0685 + row * 0.0235), LabFrontKit.INK, "sign", _keys)
		label.rotation.x = -PI / 2.0 + 0.2
		label.visibility_range_end = 2.5
	_carriage = pivot(Vector3(0, 0.175, -0.085))
	part(LabFrontKit.join([[Blocks.cylinder_mesh(Vector3(0.042, 0.34, 0.042), "#1c1a17 r0.6"), LabFrontKit.at(0, 0, 0, Vector3(0, 0, PI / 2.0))],
		[Blocks.cylinder_mesh(Vector3(0.046, 0.02, 0.046), "#26282a r0.4"), LabFrontKit.at(0.185, 0, 0, Vector3(0, 0, PI / 2.0))],
		[Blocks.cylinder_mesh(Vector3(0.046, 0.02, 0.046), "#26282a r0.4"), LabFrontKit.at(-0.185, 0, 0, Vector3(0, 0, PI / 2.0))],
		[Blocks.box_mesh(Vector3(0.38, 0.012, 0.05), "#b9bcbd r0.35 m0.8"), LabFrontKit.at(0, -0.02, -0.01)],
		[Shapes.tube(PackedVector3Array([Vector3(-0.18, 0.01, 0.01), Vector3(-0.21, 0.03, 0.05), Vector3(-0.215, 0.035, 0.08)]), 0.004, Blocks.material("#b9bcbd r0.3 m0.9"), 6), Transform3D.IDENTITY]]), Vector3.ZERO, _carriage)
	_paper = pivot(Vector3(0, 0.018, -0.004), _carriage)
	_paper.rotation.x = -0.22
	box(Vector3(0.216, 0.2, 0.001), Vector3(0, 0.1, 0), "#ece6d4 r0.9", _paper).visibility_range_end = 0.0
	_sheet = words("", 0.0125, Vector3(-0.098, 0.012, 0.0012), LabFrontKit.INK, "typed", _paper)
	_sheet.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_sheet.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_station = station("Use the typewriter", "Type anything.     [Enter]  New line     [Esc]  Leave", Vector3(0.42, 0.26, 0.38), Vector3(0, 0.13, 0), Vector3(0, 0.5, 0.36), Vector3(0, 0.17, -0.03))
	_station.field_of_view = 48.0
	_station.pressed.connect(_on_pressed)
	_show()


func capture() -> Variant:
	return Array(lines)


func restore(state: Variant) -> void:
	lines = PackedStringArray(state as Array)
	if lines.is_empty():
		lines = [""]
	_show()


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_new_line()
	elif key.unicode >= 32 and key.unicode < 127:
		type(String.chr(key.unicode))


func type(letter: String) -> void:
	if lines[-1].length() >= ACROSS:
		_new_line()
	lines[-1] += letter
	sound("greenhouse_type", Vector3(0, 0.15, 0), -9.0, randf_range(0.94, 1.06))
	var dip := create_tween()
	dip.tween_property(_keys, "position:y", -0.002, 0.03)
	dip.tween_property(_keys, "position:y", 0.0, 0.06)
	_show()
	if lines[-1].length() == ACROSS - 5:
		sound("desk_bell", Vector3(0, 0.15, 0), -18.0, 1.7)


func _new_line() -> void:
	lines.append("")
	if lines.size() > LINES * 3:
		lines = lines.slice(-LINES * 2)
	sound("greenhouse_type_return", Vector3(0, 0.15, 0), -9.0)
	_show()


func _show() -> void:
	_sheet.text = "\n".join(lines.slice(-9))
	_carriage.position.x = 0.09 - lines[-1].length() * LETTER
