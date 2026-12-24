extends Prop
## A typewriter whose keys work. What the keyboard types goes on real paper.

const COLUMNS := 34
const BELL_AT := 28
const ROWS := 20
const ROW := 0.0105
const EDGE := 0.103 # Half the width of the typing.
const PAPER_WIDTH := 0.232
const PITCH := 0.0195
const PLATEN := Vector3(0, 0.155, -0.075)
const LEAN := -0.3
const KEYS: Array[String] = ["1234567890", "QWERTYUIOP", "ASDFGHJKL;", "ZXCVBNM,./"]
const HINT := "Type.      [Enter]  New line      [Tab]  Take the page"

## Types a line by itself once, while the player is elsewhere.
@export var haunted := false

var lines: Array[String] = [""]

var _station: PropStation
var _carriage: Node3D
var _sheet: Node3D
var _paper: MeshInstance3D
var _typed: Label3D
var _keys: MultiMesh
var _arm: Node3D
var _pressed: Dictionary[int, float] = {}
var _ghost := ""
var _wait := 0.0
var _ghosts := 0


func _ready() -> void:
	remember()
	add_to_group(RadioNews.WATCHED)
	_make_carriage()
	_make_keys()
	var focus := Vector3(0, 0.17, -0.03)
	_station = station("Type", HINT, Vector3(0.42, 0.24, 0.4), Vector3(0, 0.12, 0), Vector3(0, 0.44, 0.34), focus)
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_ghost = ""
		set_process(true))
	_station.finished.connect(_wait_for_quiet)
	_write()
	set_process(false)


func text() -> String:
	return "\n".join(lines).strip_edges()


func room_says() -> String:
	return "" if text().is_empty() else "typed"


func capture() -> Variant:
	return {"lines": lines, "ghosts": _ghosts}


func restore(state: Variant) -> void:
	lines.assign(state.lines)
	_ghosts = int(state.ghosts)
	_write()


func type(letter: String) -> void:
	if lines[-1].length() >= COLUMNS:
		new_line()
	if lines.size() > ROWS:
		return
	lines[-1] += letter
	_strike(letter)
	sound("radio_type_key", PLATEN, -8.0, randf_range(0.94, 1.06))
	if lines[-1].length() == BELL_AT:
		sound("radio_type_bell", PLATEN, -14.0)
	_write()


func new_line() -> void:
	if lines.size() >= ROWS:
		sound("radio_type_bell", PLATEN, -10.0)
		_station.say_hint("The page is full.      [Tab]  Take the page")
		return
	lines.append("")
	sound("radio_type_return", PLATEN, -8.0)
	_write()


func rub_out() -> void:
	if not lines[-1].is_empty():
		lines[-1] = lines[-1].left(-1)
	elif lines.size() > 1:
		lines.pop_back()
	else:
		return
	sound("click", PLATEN, -16.0, 1.2)
	_write()


func take_page(player: Player) -> void:
	if text().is_empty():
		_station.say_hint("The page is blank.")
		return
	var held := RadioNews.page("page:typed", "Typed page", "", text())
	lines = [""]
	_write()
	sound("radio_tear", PLATEN, -12.0, 1.3)
	_station.leave()
	Hands.of(player).take(held)


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		new_line()
	elif key.physical_keycode == KEY_TAB:
		take_page(_station.player)
	elif key.physical_keycode == KEY_BACKSPACE:
		rub_out()
	elif key.unicode >= 32 and not key.ctrl_pressed and not key.alt_pressed and not key.meta_pressed:
		type(String.chr(key.unicode))


func _process(delta: float) -> void:
	for index: int in _pressed.keys():
		_pressed[index] -= delta * 9.0
		var depth := maxf(_pressed[index], 0.0)
		_keys.set_instance_transform(index, Transform3D(Basis.IDENTITY, _key_at(index) + Vector3.DOWN * 0.007 * depth))
		if depth <= 0.0:
			_pressed.erase(index)
	_arm.rotation.x = lerpf(_arm.rotation.x, 0.0, 1.0 - exp(-26.0 * delta))
	if _ghost.is_empty():
		if _pressed.is_empty() and not _station.in_use():
			set_process(false)
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(0.13, 0.34)
		type(_ghost[0])
		_ghost = _ghost.substr(1)


## Once left alone, it has something to add.
func _wait_for_quiet() -> void:
	if not haunted or _ghosts > 0 or not is_inside_tree():
		return
	await get_tree().create_timer(30.0, false).timeout
	haunt()


func haunt() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if _station.in_use() or _ghosts > 0 or player == null or player.global_position.distance_to(global_position) < 3.0:
		return
	_ghosts += 1
	if not lines[-1].is_empty():
		new_line()
	var said: Array = RadioNews.data().typist
	_ghost = String(said[randi() % said.size()])
	_wait = 0.8
	set_process(true)


func _strike(letter: String) -> void:
	_arm.rotation.x = -1.1
	for row: int in KEYS.size():
		var column := KEYS[row].find(letter.to_upper())
		if column >= 0:
			_pressed[row * 10 + column] = 1.0


func _write() -> void:
	_typed.text = "\n".join(lines.map(func(line: String) -> String: return line if not line.is_empty() else " "))
	var up := lines.size() * ROW
	_sheet.position.y = up
	_carriage.position.x = EDGE - _typed.font.get_string_size(lines[-1], HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x * _typed.pixel_size
	_paper.mesh = RadioNews.ribbon(PackedVector3Array([Vector3(0, -up - 0.01, 0), Vector3(0, 0.05, 0)]), PAPER_WIDTH)


func _make_carriage() -> void:
	_carriage = pivot(PLATEN)
	cylinder(0.019, 0.29, Vector3.ZERO, "plastic_black", _carriage).rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		cylinder(0.023, 0.02, Vector3(side * 0.158, 0, 0), "metal_dark", _carriage).rotation.z = PI / 2.0
	box(Vector3(0.29, 0.004, 0.006), Vector3(0, 0.036, 0.018), "chrome", _carriage)
	for side: float in [-1.0, 1.0]:
		cylinder(0.008, 0.012, Vector3(side * 0.07, 0.036, 0.02), "plastic_black", _carriage).rotation.z = PI / 2.0
	tube([Vector3(-0.15, 0.0, 0.0), Vector3(-0.18, 0.01, 0.03), Vector3(-0.2, 0.02, 0.085)], 0.004, "chrome", _carriage)
	var lean := pivot(Vector3(0, 0.012, 0.016), _carriage)
	lean.rotation.x = LEAN
	_sheet = pivot(Vector3.ZERO, lean)
	_paper = part(RadioNews.ribbon(PackedVector3Array([Vector3.ZERO, Vector3(0, 0.05, 0)]), PAPER_WIDTH), Vector3.ZERO, _sheet)
	_typed = RadioNews.lettering(_sheet, ROW, Vector3(-EDGE, 0, 0.0012))
	_typed.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_arm = pivot(Vector3(0, 0.125, 0.01))
	box(Vector3(0.004, 0.05, 0.004), Vector3(0, 0.0, 0.03), "chrome", _arm)
	_arm.get_child(0).rotation = Vector3(PI / 2.0 - 0.3, 0, 0)


func _make_keys() -> void:
	_keys = MultiMesh.new()
	_keys.transform_format = MultiMesh.TRANSFORM_3D
	_keys.mesh = Blocks.cylinder_mesh(Vector3(0.0155, 0.007, 0.0155), "#2a2420 r0.35")
	_keys.instance_count = 40
	for i: int in 40:
		_keys.set_instance_transform(i, Transform3D(Basis.IDENTITY, _key_at(i)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _keys
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	# The terminal font gives every letter the same room, so one label fits a row.
	var font := Lettering.font("terminal")
	for row: int in 4:
		var label := Label3D.new()
		label.font = font
		label.font_size = 48
		label.outline_size = 0
		label.text = " ".join(KEYS[row].split(""))
		label.pixel_size = PITCH / (font.get_string_size("AA", HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x)
		label.modulate = Color("f0e6cc")
		label.rotation.x = -PI / 2.0
		label.position = _key_at(row * 10).lerp(_key_at(row * 10 + 9), 0.5) + Vector3(0, 0.0042, 0)
		label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		add_child(label)


func _key_at(index: int) -> Vector3:
	var row := index / 10
	return Vector3((index % 10 - 4.5) * PITCH + row * 0.004 - 0.006, 0.094 - row * 0.012, 0.05 + row * 0.0235)
