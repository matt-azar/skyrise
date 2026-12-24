extends Prop
## Mr. Pell's desk: a lamp on a chain, the ledger, a letter in the drawer, and an
## adding machine that adds. He sat on the -Z side.

const MACHINE := Vector3(0.46, 0.76, -0.06)
const TAPE_LINES := 7
const DRAWER := Vector3(0.48, 0.65, -0.3)

var lamp_on := true
var drawer_open := false
var tape: Array = ["0.35 +", "0.35 +", "0.35 +", "1.05 T"]
var total := 1.05

var _light: OmniLight3D
var _bulb: MeshInstance3D
var _chain: Interactable
var _drawer: Node3D
var _drawer_handle: Interactable
var _station: PropStation
var _entry := 0
var _typed: Label3D
var _print: Label3D
var _paper: Node3D
var _lever: Node3D


func _ready() -> void:
	remember()
	_add_lamp()
	_add_drawer()
	_add_machine()
	var ledger := Document.new()
	ledger.text = "bowling/ledger"
	add_child(ledger)
	ledger.position = Vector3(-0.12, 0.7925, -0.078)
	ledger.rotation.y = PI


func capture() -> Variant:
	return {"lamp": lamp_on, "drawer": drawer_open, "tape": tape, "total": total}


func restore(state: Variant) -> void:
	lamp_on = bool(state.lamp)
	drawer_open = bool(state.drawer)
	tape = state.tape
	total = float(state.total)
	_show_lamp()
	_slide(true)
	_show_tape()


func _add_lamp() -> void:
	var made := BowlingAssembly.new()
	var foot := Vector3(-0.5, 0.76, -0.2)
	made.lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.078, 0.006), Vector2(0.06, 0.016), Vector2(0.012, 0.024), Vector2(0, 0.024)], foot, "#b08a3c r0.28 m1", Vector3.ZERO, 28)
	made.tube([foot + Vector3(0, 0.02, 0), foot + Vector3(-0.012, 0.2, 0.0), foot + Vector3(0.0, 0.34, 0), foot + Vector3(0.05, 0.42, 0), foot + Vector3(0.12, 0.435, 0)], 0.006, "#b08a3c r0.28 m1")
	made.lathe([Vector2(0.115, 0), Vector2(0.112, 0.014), Vector2(0.075, 0.07), Vector2(0.03, 0.1), Vector2(0.0, 0.104)], foot + Vector3(0.12, 0.335, 0), "#d4622a r0.35", Vector3.ZERO, 28)
	made.lathe([Vector2(0.0, 0.1), Vector2(0.028, 0.096), Vector2(0.072, 0.067), Vector2(0.109, 0.013), Vector2(0.113, 0)], foot + Vector3(0.12, 0.335, 0), "#efe2c6 r0.5", Vector3.ZERO, 28)
	made.tube([foot + Vector3(0.17, 0.36, -0.03), foot + Vector3(0.17, 0.27, -0.03)], 0.0014, "#b08a3c r0.28 m1", 5)
	made.ball(Vector3.ONE * 0.012, foot + Vector3(0.17, 0.265, -0.03), "#b08a3c r0.28 m1")
	part(made.build(), Vector3.ZERO)
	_bulb = ball(0.03, foot + Vector3(0.12, 0.37, 0), "#efe8d6 r0.3")
	_light = lamp(foot + Vector3(0.12, 0.3, 0), Color("ffb469"), 0.9, 2.2)
	_chain = handle("", Vector3(0.26, 0.24, 0.26), foot + Vector3(0.12, 0.36, 0), func(_player: Player) -> void:
		lamp_on = not lamp_on
		sound("bowling_lamp_chain", foot + Vector3(0.12, 0.3, 0), -10.0)
		_show_lamp())
	_show_lamp()


func _show_lamp() -> void:
	_light.visible = lamp_on
	_bulb.material_override = Blocks.material("#ffdca8 g3") if lamp_on else null
	_chain.prompt = "Pull the lamp chain"


func _add_drawer() -> void:
	_drawer = pivot(DRAWER)
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.4, 0.115, 0.016), 0.004, Vector3(0, 0, -0.012), "#1d6b6e r0.4")
	made.rounded(Vector3(0.12, 0.012, 0.016), 0.004, Vector3(0, 0.02, -0.026), "#b08a3c r0.28 m1")
	made.box(Vector3(0.38, 0.008, 0.34), Vector3(0, -0.045, 0.165), "maple")
	for side: float in [-1.0, 1.0]:
		made.box(Vector3(0.008, 0.075, 0.34), Vector3(side * 0.186, -0.01, 0.165), "maple")
	made.box(Vector3(0.09, 0.02, 0.05), Vector3(-0.12, -0.03, 0.26), "#7a2a22 r0.5")
	made.box(Vector3(0.11, 0.05, 0.22), Vector3(0.115, -0.015, 0.14), "#efe8d6 r0.9") # Envelopes
	part(made.build(), Vector3.ZERO, _drawer)
	var letter := Document.new()
	letter.text = "bowling/closing"
	_drawer.add_child(letter)
	letter.position = Vector3(-0.05, -0.038, 0.16)
	letter.rotation.y = PI + 0.08
	_drawer_handle = handle("", Vector3(0.4, 0.12, 0.05), Vector3(0, 0, -0.025), func(_player: Player) -> void:
		drawer_open = not drawer_open
		sound("bowling_drawer", DRAWER, -10.0, 1.0 if drawer_open else 1.1)
		_slide(false), _drawer)
	_slide(true)


func _slide(instant: bool) -> void:
	_drawer_handle.prompt = "Close the drawer" if drawer_open else "Open the drawer"
	var to := DRAWER.z - (0.3 if drawer_open else 0.0)
	if instant:
		_drawer.position.z = to
	else:
		create_tween().tween_property(_drawer, "position:z", to, 0.4).set_trans(Tween.TRANS_SINE)


## The machine faces -Z, like whoever sat here.
func _add_machine() -> void:
	var root := pivot(MACHINE)
	root.rotation.y = PI
	var made := BowlingAssembly.new()
	made.prism(PackedVector2Array([Vector2(-0.14, 0), Vector2(0.14, 0), Vector2(0.14, 0.035), Vector2(-0.02, 0.1), Vector2(-0.05, 0.135), Vector2(-0.14, 0.135)]), 0.21, Vector3.ZERO, "#efe2c6 r0.45", Vector3(0, -90, 0))
	made.rounded(Vector3(0.222, 0.02, 0.292), 0.006, Vector3(0, 0.01, 0), "#23211f r0.6")
	var tilt := -90.0 + rad_to_deg(atan2(0.065, 0.16)) # The keys lie along the slope.
	for i: int in 12:
		var spot := Vector3((i % 3 - 1) * 0.036 - 0.03, 0.0, 0.032 + (i / 3) * 0.029)
		spot.y = 0.1 - (spot.z - 0.02) * 0.406 + 0.007
		made.cylinder(0.0125, 0.012, spot, "#23211f r0.35" if i < 9 or i == 10 else "#1d6b6e r0.35", Vector3(tilt + 90.0, 0, 0), 14)
		made.text(["7", "8", "9", "4", "5", "6", "1", "2", "3", "", "0", ""][i], 0.017, spot + Vector3(0, 0.0065, 0.0026), "#efe2c6 r0.6", "bold", Vector3(tilt, 0, 0))
	for i: int in 2:
		var z := 0.045 + i * 0.05
		made.rounded(Vector3(0.032, 0.014, 0.04), 0.004, Vector3(0.066, 0.1 - (z - 0.02) * 0.406 + 0.007, z), ["#1d6b6e r0.35", "#b02a22 r0.35"][i], Vector3(tilt + 90.0, 0, 0))
		made.text(["+", "T"][i], 0.026, Vector3(0.066, 0.1 - (z - 0.02) * 0.406 + 0.0148, z + 0.003), "#efe2c6 r0.6", "bold", Vector3(tilt, 0, 0))
	made.text("SUMMIT", 0.016, Vector3(0, 0.024, 0.1407), "#d4622a r0.5", "bold")
	made.cylinder(0.026, 0.07, Vector3(0, 0.152, -0.1), "#f6f0e0 r0.9", Vector3(0, 0, 90))
	made.cylinder(0.006, 0.12, Vector3(0, 0.152, -0.1), "chrome", Vector3(0, 0, 90))
	for side: float in [-1.0, 1.0]:
		made.rounded(Vector3(0.008, 0.05, 0.03), 0.003, Vector3(side * 0.056, 0.145, -0.1), "#23211f r0.5")
	made.box(Vector3(0.1, 0.02, 0.004), Vector3(0, 0.14, -0.045), "#8fb0a8 r0.1 a0.5", Vector3(-30, 0, 0))
	part(made.build(), Vector3.ZERO, root)
	_paper = pivot(Vector3(0, 0.13, -0.062), root)
	_paper.rotation.x = -0.3
	box(Vector3(0.066, 0.13, 0.0006), Vector3(0, 0.065, 0), "#f6f0e0 r0.9", _paper)
	_print = words("", 0.0145, Vector3(0.029, 0.008, 0.0009), Color("3a2a5a"), "terminal", _paper)
	_print.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_print.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_print.line_spacing = -8.0
	_typed = words("", 0.017, Vector3(0.045, 0.121, -0.0318), Color("23211f"), "terminal", root)
	_typed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_typed.rotation.x = -0.72
	_lever = pivot(Vector3(0.112, 0.07, -0.04), root)
	tube([Vector3.ZERO, Vector3(0.016, 0.03, 0.0), Vector3(0.018, 0.1, 0.01)], 0.004, "chrome", _lever)
	ball(0.011, Vector3(0.018, 0.108, 0.011), "#23211f r0.4", _lever)
	_station = station("Use the adding machine", "[0] to [9]  Type      [Space]  Add      [Q]  Total      [Esc]  Step back",
			Vector3(0.26, 0.24, 0.32), MACHINE + Vector3(0, 0.12, 0), MACHINE + Vector3(0, 0.38, -0.27), MACHINE + Vector3(0, 0.11, 0.0))
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(func() -> void: _type(0))
	_show_tape()


func _on_pressed(event: InputEvent) -> void:
	var digit := _digit(event)
	if digit >= 0:
		if _entry < 100000:
			_type(_entry * 10 + digit)
			sound("bowling_adding_key", MACHINE, -9.0, randf_range(0.94, 1.06))
	elif event.is_action_pressed(&"extra"):
		_print_line("%.2f T" % total)
		total = 0.0
		_pull("bowling_adding_total")
	elif event.is_action_pressed(&"fire") and _station.is_held() and _entry > 0:
		total += _entry / 100.0
		_print_line("%.2f +" % (_entry / 100.0))
		_type(0)
		_pull("bowling_adding_total")


static func _digit(event: InputEvent) -> int:
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var code := (event as InputEventKey).physical_keycode
		if code >= KEY_0 and code <= KEY_9:
			return code - KEY_0
		if code >= KEY_KP_0 and code <= KEY_KP_9:
			return code - KEY_KP_0
	return -1


func _type(cents: int) -> void:
	_entry = cents
	_typed.text = "%.2f" % (cents / 100.0) if cents > 0 else ""


func _print_line(line: String) -> void:
	tape.append(line)
	if tape.size() > TAPE_LINES:
		tape = tape.slice(-TAPE_LINES)
	_show_tape()


func _show_tape() -> void:
	_print.text = "\n".join(PackedStringArray(tape))


func _pull(noise: String) -> void:
	sound(noise, MACHINE, -7.0)
	_lever.rotation.x = 0.0
	var tween := create_tween()
	tween.tween_property(_lever, "rotation:x", 0.9, 0.18).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_lever, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_BACK)
