class_name LabSignalsDesk
extends Prop
## The computer's console: the picture tube that folds a tape into rows, and eight
## switches that add. The operator sits at +Z.

const TUBE := Vector3(0.52, 0.0, 0.004)
const DRAW_SPEED := 260.0 # Pulses a second
const LOOK_SECONDS := 1.4

var total := 0
var _switches := 0

var _net: LabSignals
var _tube: ShaderMaterial
var _lamps: ShaderMaterial
var _levers: Array[Node3D] = []
var _wheel: Node3D
var _figures: Array[Label3D] = []
var _sum: Label3D
var _picture: PropStation
var _console: PropStation
var _print: MeshInstance3D
var _keys: Array[MeshInstance3D] = []
var _shown := 0.0
var _count := 0
var _looked := 0.0
var _held := 0.0


func _ready() -> void:
	remember()
	var upright := pivot(Vector3(0, 1.425, -0.217))
	var slope := LabSignalsKit.plane(self, LabSignalsKit.SLOPE)
	part(LabSignalsKit.panel("desk_upright"), Vector3.ZERO, upright)
	part(LabSignalsKit.panel("desk_slope"), Vector3.ZERO, slope)
	_tube = ShaderMaterial.new()
	_tube.shader = load("res://game/props/secret_lab/signals_tube.gdshader") as Shader
	part(LabSignalsKit.quad(Vector2(0.45, 0.45), _tube), TUBE, upright)
	_lamps = ShaderMaterial.new()
	_lamps.shader = load("res://game/props/secret_lab/signals_lamps.gdshader") as Shader
	_lamps.set_shader_parameter(&"cells", Vector2(20, 7))
	_lamps.set_shader_parameter(&"shape", Vector2(0.92, 0.34))
	_lamps.set_shader_parameter(&"seed", 3.0)
	part(LabSignalsKit.quad(Vector2(0.92, 0.34), _lamps), Vector3(-0.5, -0.01, 0.004), upright)
	for i: int in 8:
		var x := -0.95 + i * 0.094
		cylinder(0.013, 0.006, Vector3(x, 0.015, 0.003), "#7f8486 r0.4 m0.8", slope).rotation.x = PI / 2.0
		var lever := pivot(Vector3(x, 0.015, 0.004), slope)
		lathe([Vector2(0.005, 0), Vector2(0.0075, 0.034), Vector2(0.0055, 0.039), Vector2(0, 0.04)], Vector3.ZERO, "#b9bcbd r0.25 m0.9", lever).rotation.x = PI / 2.0
		_levers.append(lever)
	for i: int in 3:
		_keys.append(LabSignalsKit.button(self, Vector3(-0.85 + i * 0.23, -0.078, 0.002), 0.02, ["#8d8b80 r0.4", "#8d8b80 r0.4", "#e4dfcd r0.5"][i], slope))
	_sum = LabSignalsKit.digits(self, "0", 0.066, Vector3(-0.05, 0.048, 0.003), slope)
	for x: float in [0.27, 0.55, 0.83]:
		_figures.append(LabSignalsKit.digits(self, "", 0.054, Vector3(x, 0.102, 0.003), slope))
	_wheel = LabSignalsKit.knob(self, Vector3(0.55, -0.055, 0.003), 0.062, slope)
	_print = LabSignalsKit.button(self, Vector3(0.83, -0.065, 0.002), 0.03, "#a81f6b r0.35", slope)
	_console = station("Work the switches", "[1] to [8]  Switches     [Space]  Add     [Q]  Clear     [W]  Lamp test",
			Vector3(1.05, 0.85, 0.1), Vector3(-0.5, 1.25, 0.08), Vector3(-0.42, 1.62, 0.72), Vector3(-0.42, 1.17, -0.12))
	_console.name = "Console"
	_console.field_of_view = 60.0
	_console.pressed.connect(_on_console)
	_picture = station("Look at the picture tube", "[A] [D]  Width     [Space]  Print",
			Vector3(0.98, 0.85, 0.1), Vector3(0.55, 1.25, 0.08), Vector3(0.55, 1.6, 0.56), Vector3(0.55, 1.26, -0.14))
	_picture.name = "Picture"
	_picture.field_of_view = 66.0
	_picture.pressed.connect(_on_picture)
	set_process(false)
	FloorManager.when_complete(_connect)


func _connect() -> void:
	_net = LabSignals.of(self)
	if _net == null:
		return
	_net.changed.connect(func(what: StringName) -> void:
		if what == &"loaded":
			_read_tape(true)
		elif what == &"width":
			_show_width())
	_read_tape(false)
	_show_switches()
	set_process(true)


# --- The picture tube


## Gives the tape's pulses to the tube, which draws them one by one if `slowly`.
func _read_tape(slowly: bool) -> void:
	var bits := _net.pulses()
	_count = bits.length()
	_shown = 0.0 if slowly else float(_count)
	if _count > 0:
		var image := Image.create_empty(64, _count / 64 + 1, false, Image.FORMAT_L8)
		for i: int in _count:
			if bits[i] == "1":
				image.set_pixel(i % 64, i / 64, Color.WHITE)
		_tube.set_shader_parameter(&"pulses", ImageTexture.create_from_image(image))
	_tube.set_shader_parameter(&"count", _count)
	_tube.set_shader_parameter(&"shown", _shown)
	_show_width()
	if slowly and _count > 0:
		_run_lamps(4.0)


func _show_width() -> void:
	_tube.set_shader_parameter(&"wide", _net.width)
	_wheel.rotation.z = deg_to_rad(150.0 - 300.0 * (_net.width - 8) / 32.0)
	_figures[0].text = "%04d" % _count
	_figures[1].text = "%02d" % _net.width
	_figures[2].text = "%02d" % (_count % _net.width) if _count > 0 else "--"
	_looked = 0.0


## A source's picture on the tube at its right width, for a picture.
func show_off(id: String) -> void:
	_net.on_show = true
	_net._keep_tape(id, false, _net.bits_of(_net.source(id), false), 1.0)
	_net.load_tape(id)
	_net.set_width(_net.right_width())
	_shown = float(_count - 1)


func turn_width(step: int) -> void:
	_net.set_width(_net.width + step)
	sound("lab_signals_detent", Vector3(0.55, 1, 0), -8.0, 1.2)


func print_picture() -> void:
	LabSignalsKit.push(_print)
	sound("lab_signals_button", Vector3(0.83, 1, 0), -4.0)
	if _count == 0:
		if _picture.in_use():
			_picture.say_hint("There is no tape on drive 1.")
		return
	_net.print_picture()
	if _picture.in_use():
		_picture.say_hint("The picture is printing on the line printer.")


func _on_picture(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		turn_width(1)
	elif event.is_action_pressed(&"left"):
		turn_width(-1)
	elif event.is_action_pressed(&"fire"):
		print_picture()


func _process(delta: float) -> void:
	if _shown < _count:
		_shown = minf(_shown + DRAW_SPEED * delta, _count)
		_tube.set_shader_parameter(&"shown", _shown + (0.0 if _shown < _count else 100.0))
	if not _picture.in_use():
		return
	var turn := _picture.stick().x # Held down, it keeps turning.
	_held = _held + delta if absf(turn) > 0.5 else 0.0
	if _held > 0.45:
		_held -= 0.12
		turn_width(int(signf(turn)))
	if _shown >= _count and _net.stands_up() and not _net.loaded in _net.seen:
		_looked += delta
		if _looked > LOOK_SECONDS:
			_net.see()
			sound("lab_signals_bell", Vector3(0.5, 1.4, 0), -12.0, 1.3)
			_picture.say_hint("The left edge is straight. [Space]  Print the picture")


# --- The switches


func _on_console(event: InputEvent) -> void:
	var pick := Captions.picked(event)
	if pick >= 0 and pick < 8:
		flip(pick)
	elif event.is_action_pressed(&"fire"):
		add()
	elif event.is_action_pressed(&"extra"):
		_press_key(1)
		total = 0
		_show_switches()
	elif event.is_action_pressed(&"forward"):
		_press_key(2)
		_lamps.set_shader_parameter(&"all_on", 1.0)
		await get_tree().create_timer(1.2, false).timeout
		_lamps.set_shader_parameter(&"all_on", 0.0)


## Flips a switch, counting from the left.
func flip(which: int) -> void:
	_switches ^= 1 << (7 - which)
	sound("lab_signals_switch", Vector3(-0.95 + which * 0.094, 1, 0), -5.0, 1.1)
	_show_switches()


func add() -> void:
	_press_key(0)
	total = (total + _switches) & 0xFFFFF
	_show_switches()
	_run_lamps(0.6)


func _press_key(which: int) -> void:
	LabSignalsKit.push(_keys[which])
	sound("lab_signals_button", Vector3(-0.6, 1, 0), -5.0)


func _show_switches() -> void:
	for i: int in 8:
		_levers[i].rotation.x = -0.45 if _switches & (1 << (7 - i)) else 0.45
	_sum.text = str(total)
	_lamps.set_shader_parameter(&"number", total)


func _run_lamps(seconds: float) -> void:
	_lamps.set_shader_parameter(&"busy", 1.0)
	for node: Node in get_tree().get_nodes_in_group(&"lab_signals_frame"):
		(node as LabSignalsFrame).work(seconds)
	await get_tree().create_timer(seconds, false).timeout
	_lamps.set_shader_parameter(&"busy", 0.0)


func capture() -> Variant:
	return {"total": total, "switches": _switches}


func restore(state: Variant) -> void:
	total = int(state.get("total", 0))
	_switches = int(state.get("switches", 0))
	_show_switches()
