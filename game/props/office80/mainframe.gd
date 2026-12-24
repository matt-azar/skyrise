extends Prop
## The Tessera's processor, with a panel of lamps and sixteen switches.
##
## The top row counts, by a step the switches set. The next two mix the count
## with the switches. The rest is a pattern that grows down the panel by a rule:
## the right-hand eight switches are the rule. A few numbers say something.

const COLUMNS := 16
const ROWS := 8
const PITCH := Vector2(0.044, 0.029)
const TOP := Vector3(-0.33, 1.612, 0.3435)
const SWITCH_Y := 1.225
const SPEEDS: Array[float] = [2.5, 6.0, 12.0, 24.0]
const AWAKE := 16.0
## Set the switches to one of these numbers and the lamps spell the answer.
const ANSWERS := {
	1986: "HELLO", 2604: "ONE PRESENT", 1017: "GOOD NIGHT", 417: "PAID", 27: "WALKING", 65535: "TOO MANY", 226: "THIS IS IVY",
}
const RULES := [30, 90, 110, 150]

## The number the switches start at.
@export var starts_at := 0

var running := true

var _switches := 0
var _speed := 2
var _levers: Array[Node3D] = []
var _lamps: MultiMesh
var _lamp_nodes: MultiMeshInstance3D
var _grid: Array[int] = []
var _count := 0
var _next := 0.0
var _message := ""
var _scroll := 0
var _testing := 0.0
var _hum: AudioStreamPlayer3D
var _knob: Node3D
var _run_lamp: MeshInstance3D


func _ready() -> void:
	_switches = starts_at if starts_at != 0 else 90
	_grid.resize(ROWS)
	_make_lamps()
	_make_switches()
	_make_buttons()
	words("TESSERA 4000", 0.045, Vector3(-0.13, 1.745, 0.362), Color("3a2c22"), "sign")
	_hum = loop("loop_office80_mainframe", Vector3(0, 0.9, 0), -11.0, 13.0)
	_hum.play(randf() * 9.0)
	_set_running(true)
	remember()


func capture() -> Dictionary:
	return {"switches": _switches, "running": running, "speed": _speed}


func restore(saved: Dictionary) -> void:
	_switches = int(saved.get("switches", _switches)) & 0xffff
	_speed = clampi(int(saved.get("speed", _speed)), 0, SPEEDS.size() - 1)
	_knob.rotation.z = _knob_angle()
	for i: int in COLUMNS:
		_lay_switch(i, false)
	_read_switches()
	_set_running(bool(saved.get("running", true)))


func _make_lamps() -> void:
	var glass := ShaderMaterial.new()
	glass.shader = load("res://game/props/office80/lamp_panel.gdshader")
	var bulb := CylinderMesh.new()
	bulb.top_radius = 0.0068
	bulb.bottom_radius = 0.0085
	bulb.height = 0.006
	bulb.radial_segments = 12
	bulb.rings = 0
	bulb.material = glass
	_lamps = MultiMesh.new()
	_lamps.transform_format = MultiMesh.TRANSFORM_3D
	_lamps.use_colors = true
	_lamps.mesh = bulb
	_lamps.instance_count = COLUMNS * ROWS
	for i: int in _lamps.instance_count:
		var at := TOP + Vector3(i % COLUMNS * PITCH.x, -floorf(float(i) / COLUMNS) * PITCH.y, 0)
		_lamps.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at))
	_lamp_nodes = MultiMeshInstance3D.new()
	_lamp_nodes.multimesh = _lamps
	_lamp_nodes.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_lamp_nodes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lamp_nodes)
	var glow := lamp(Vector3(0, 1.45, 0.6), Color("ffb060"), 0.22, 1.4)
	glow.distance_fade_begin = 10.0
	glow.light_specular = 0.0


func _make_switches() -> void:
	for i: int in COLUMNS:
		var x := TOP.x + i * PITCH.x
		var lever := pivot(Vector3(x, SWITCH_Y, 0.347))
		var stem := lathe([Vector2(0.0025, 0), Vector2(0.003, 0.012), Vector2(0.0048, 0.024), Vector2(0.0045, 0.028), Vector2(0, 0.0295)], Vector3.ZERO, "chrome", lever)
		stem.rotation.x = PI / 2.0
		_levers.append(lever)
		words(str(COLUMNS - 1 - i), 0.012, Vector3(x, 1.262, 0.3435), Color("e6dcc0"), "sign").visibility_range_end = 3.0
		var bit := i
		handle("Flip switch %d" % (COLUMNS - 1 - i), Vector3(0.042, 0.085, 0.05), Vector3(x, SWITCH_Y, 0.36), func(_player: Player) -> void: _flip(bit))
		_lay_switch(i, false)


func _make_buttons() -> void:
	for button: Array in [
		["RUN", -0.33, "#6f7a66 r0.45", "Run", func() -> void: _set_running(true)],
		["HALT", -0.25, "#b5562a r0.5", "Halt the processor", func() -> void: _set_running(false)],
		["STEP", -0.17, "#cfc4a8 r0.5", "Step once", func() -> void:
			_set_running(false)
			_step()],
		["CLEAR", -0.09, "#cfc4a8 r0.5", "Clear", _clear],
		["LAMP TEST", 0.01, "#c79a34 r0.5", "Test the lamps", func() -> void: _testing = 1.2],
	]:
		var at := Vector3(button[1], 1.06, 0.348)
		var cap := rounded(Vector3(0.05, 0.03, 0.016), 0.004, at, button[2])
		words(button[0], 0.013, at + Vector3(0, 0.028, -0.004), Color("e6dcc0"), "sign").visibility_range_end = 4.0
		var action: Callable = button[4]
		handle(button[3], Vector3(0.07, 0.07, 0.04), at + Vector3(0, 0.005, 0.005), func(_player: Player) -> void:
			sound("office80_panel_button", at, -9.0)
			var push := create_tween()
			push.tween_property(cap, "position:z", 0.342, 0.05)
			push.tween_property(cap, "position:z", 0.348, 0.12)
			action.call())
	_run_lamp = cylinder(0.009, 0.008, Vector3(0.09, 1.06, 0.345), "#62f08a g1.1")
	_run_lamp.rotation.x = PI / 2.0
	_knob = pivot(Vector3(0.28, 1.06, 0.344))
	lathe([Vector2(0.028, 0), Vector2(0.026, 0.016), Vector2(0.02, 0.02), Vector2(0, 0.02)], Vector3.ZERO, "#15120f r0.4", _knob).rotation.x = PI / 2.0
	box(Vector3(0.004, 0.022, 0.003), Vector3(0, 0.013, 0.02), "#ece6d4 r0.6", _knob)
	_knob.rotation.z = _knob_angle()
	words("SPEED", 0.013, Vector3(0.28, 1.104, 0.344), Color("e6dcc0"), "sign").visibility_range_end = 4.0
	handle("Turn the speed knob", Vector3(0.09, 0.09, 0.05), Vector3(0.28, 1.06, 0.36), func(_player: Player) -> void:
		_speed = (_speed + 1) % SPEEDS.size()
		sound("office80_toggle", _knob.position, -10.0, 0.7)
		create_tween().tween_property(_knob, "rotation:z", _knob_angle(), 0.1))


func _knob_angle() -> float:
	return deg_to_rad(60.0 - 40.0 * _speed)


func _is_up(i: int) -> bool:
	return bool(_switches >> (COLUMNS - 1 - i) & 1)


func _lay_switch(i: int, slowly := true) -> void:
	var angle := -0.42 if _is_up(i) else 0.42
	if slowly:
		create_tween().tween_property(_levers[i], "rotation:x", angle, 0.05)
	else:
		_levers[i].rotation.x = angle


func _flip(i: int) -> void:
	_switches ^= 1 << (COLUMNS - 1 - i)
	_lay_switch(i)
	sound("office80_toggle", _levers[i].position, -8.0, 1.05 if _is_up(i) else 0.95)
	fact("office80_mainframe")
	_read_switches()
	if not running:
		_grid[1] = _switches
		_show()


func _read_switches() -> void:
	_message = ANSWERS.get(_switches, "")
	_scroll = 0


func _set_running(run: bool) -> void:
	running = run
	_run_lamp.mesh = _run_lamp.mesh.duplicate()
	(_run_lamp.mesh as CylinderMesh).material = Blocks.material("#62f08a g1.1" if run else "#7a2010 g0.6")
	create_tween().tween_property(_hum, "pitch_scale", 1.0 if run else 0.72, 1.2)
	_show()


func _clear() -> void:
	_count = 0
	_scroll = 0
	_grid.fill(0)
	_grid[3] = 0x0180
	_show()


func _process(delta: float) -> void:
	if _testing > 0.0:
		_testing -= delta
		if _testing > 0.0 or not running:
			_show()
			return
	if not running:
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = 1.0 / SPEEDS[_speed]
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_squared_to(global_position) < AWAKE * AWAKE:
		_step()


func _step() -> void:
	if not _message.is_empty():
		_step_message()
	else:
		_count = (_count + (_switches | 1)) & 0xffff
		_grid[0] = _count
		_grid[1] = _count ^ _switches
		_grid[2] = _turned(_switches, _count % COLUMNS) & (_grid[1] | _count >> 3)
		for row: int in range(ROWS - 1, 3, -1):
			_grid[row] = _grid[row - 1]
		var rule := _switches & 0xff
		var line := 0
		for i: int in COLUMNS:
			var near := (_grid[4] >> posmod(i + 1, COLUMNS) & 1) << 2 | (_grid[4] >> i & 1) << 1 | (_grid[4] >> posmod(i - 1, COLUMNS) & 1)
			line |= (rule >> near & 1) << i
		if line == 0 or line == 0xffff or line == _grid[4]: # Died out. Seed it again from the count.
			line ^= 1 << (_count % COLUMNS) if _switches != 0 else 0
		_grid[3] = line
	_show()


func _step_message() -> void:
	_grid.fill(0)
	for i: int in COLUMNS:
		var dot := _scroll - COLUMNS + i
		if dot < 0 or dot % PixelFont.WIDTH == PixelFont.WIDTH - 1:
			continue
		var letter := floori(float(dot) / PixelFont.WIDTH)
		if letter >= _message.length() or not PixelFont.DOTS.has(_message[letter]):
			continue
		for row: int in PixelFont.HEIGHT:
			if int(PixelFont.DOTS[_message[letter]][row]) >> (4 - dot % PixelFont.WIDTH) & 1:
				_grid[row] |= 1 << (COLUMNS - 1 - i)
	_scroll = (_scroll + 1) % (_message.length() * PixelFont.WIDTH + COLUMNS)


static func _turned(value: int, by: int) -> int:
	return (value << by | value >> (COLUMNS - by)) & 0xffff


func _show() -> void:
	for i: int in COLUMNS * ROWS:
		var row := floori(float(i) / COLUMNS)
		var lit := _testing > 0.0 or bool(_grid[row] >> (COLUMNS - 1 - i % COLUMNS) & 1)
		var tint := Color("ff8a28") if row < 3 or not _message.is_empty() else Color("ffc060") if row == 3 else Color("ff6a20")
		tint.a = 1.0 if lit else 0.0
		_lamps.set_instance_color(i, tint)
