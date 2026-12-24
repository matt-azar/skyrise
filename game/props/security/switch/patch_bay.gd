extends Prop
## Where the camera lines come in. Eight cords run from the lines above to the
## cells below, and some are crossed. The lamp over a jack is green when its own
## line is in it, the little screen shows what comes down the cord, and the
## tester says it in words.

signal cleared

const LINES := 8
const LEFT := -1.0
const PITCH := 0.2
const TOP := 1.86
const LOW := 1.22
const FACE := -0.03
const STRAIGHT: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7]
const CORDS: Array[String] = ["#7a2a22 r0.5", "#c9b98a r0.5", "#2f5a4c r0.5", "#33506b r0.5", "#e0a040 r0.5", "#5b3f63 r0.5", "#20302c r0.5", "#8a4a26 r0.5"]
const HINT := "[A] [D]  Choose a jack     [Space]  %s     [W]  Test"

## The line in each jack, or -1 for an empty one.
var order: Array[int] = [0, 3, 2, 1, 4, 6, 7, 5]
var in_hand := -1

var _at := 0
var _net: SecurityNet
var _lines: Array[int] = [] # Into the net's cameras.
var _station: PropStation
var _cords: Array[MeshInstance3D] = []
var _plugs: Array[MeshInstance3D] = []
var _lamps: Array[MeshInstance3D] = []
var _mark: Node3D
var _view: SecurityView
var _meter: Label3D
var _needle: Node3D


func _ready() -> void:
	remember()
	_net = SecurityNet.of(self)
	_find_lines()
	words("LINES IN", 0.03, Vector3(-0.3, 2.0, -0.036), Color("d9d0b6"), "sign")
	words("CELLS", 0.03, Vector3(-0.3, 0.985, -0.036), Color("d9d0b6"), "sign")
	for i: int in LINES:
		var x := LEFT + i * PITCH
		for y: float in [TOP - 0.065, LOW - 0.075]:
			var plate := words("%s\n%s" % [_number(i), _name(i)], 0.021, Vector3(x, y, FACE - 0.003), Color("e8e2cc"), "sign")
			plate.width = 0.18 / plate.pixel_size
			plate.line_spacing = -8
			plate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var lamp_glass := ball(0.014, Vector3(x, LOW + 0.08, FACE), "#3a2f1c r0.4")
		_lamps.append(lamp_glass)
		_cords.append(part(null, Vector3.ZERO))
		var plug := cylinder(0.014, 0.07, Vector3.ZERO, "#1b1e1d r0.4")
		plug.rotation.x = PI / 2.0
		_plugs.append(plug)
		var stub := cylinder(0.014, 0.05, Vector3(x, TOP, FACE + 0.025), CORDS[i])
		stub.rotation.x = PI / 2.0
	_mark = pivot(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.006, 0.1, 0.004), Vector3(side * 0.06, 0, 0), "#ffb45a g2", _mark)
	_mark.hide()
	_view = SecurityView.new()
	_view.size = Vector2(0.48, 0.3)
	_view.position = Vector3(0.87, 1.82, 0.003)
	add_child(_view)
	_view.hide()
	box(Vector3(0.48, 0.3, 0.002), Vector3(0.87, 1.82, 0.0005), "#0b0f0e r0.2")
	box(Vector3(0.42, 0.13, 0.003), Vector3(0.87, 1.36, -0.013), "#e8dfc0 r0.5 g0.15")
	_meter = words("", 0.025, Vector3(0.87, 1.36, -0.01), Color("26241f"), "typed")
	_meter.width = 0.4 / _meter.pixel_size
	_meter.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words("TESTER", 0.022, Vector3(0.87, 1.445, -0.012), Color("d9d0b6"), "sign")
	_needle = pivot(Vector3(0.87, 1.13, -0.012))
	box(Vector3(0.004, 0.11, 0.003), Vector3(0, 0.055, 0.004), "#a03020 r0.4", _needle)
	cylinder(0.012, 0.01, Vector3.ZERO, "#1b1e1d r0.4", _needle).rotation.x = PI / 2.0
	for i: int in 7:
		var turn := lerpf(-0.9, 0.9, i / 6.0)
		var tick := box(Vector3(0.003, 0.016, 0.002), Vector3(0.87 + sin(turn) * 0.13, 1.13 + cos(turn) * 0.13, -0.013), "#e8dfc0 r0.5")
		tick.rotation.z = -turn
	handle("Cross them again, for practice", Vector3(0.1, 0.1, 0.08), Vector3(1.08, 1.14, 0.0), func(_player: Player) -> void: drill()).name = "Drill"
	cylinder(0.022, 0.03, Vector3(1.08, 1.14, -0.005), "#a03020 r0.35").rotation.x = PI / 2.0
	words("DRILL", 0.018, Vector3(1.08, 1.095, -0.012), Color("d9d0b6"), "sign")
	_station = station("Work the patch bay", "", Vector3(1.7, 1.15, 0.2), Vector3(-0.3, 1.45, 0.02), Vector3(-0.06, 1.5, 0.94), Vector3(-0.06, 1.47, 0))
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_on_key)
	_show()


## The first camera of eight floors, spread over the building.
func _find_lines() -> void:
	var firsts: Array[int] = []
	for i: int in _net.cameras.size():
		if not _net.is_live(i) and (i == 0 or _net.cameras[i].floor != _net.cameras[i - 1].floor):
			firsts.append(i)
	for i: int in LINES:
		_lines.append(firsts[i * firsts.size() / LINES] if not firsts.is_empty() else 0)


func _number(i: int) -> String:
	return String(Building.stop_at(int(_net.cameras[_lines[i]].level)).label)


func _name(i: int) -> String:
	return String(_net.cameras[_lines[i]].name).to_upper()


func is_clear() -> bool:
	return order == STRAIGHT


func drill() -> void:
	in_hand = -1
	order.shuffle()
	if is_clear():
		order = [1, 0, 2, 3, 4, 5, 6, 7]
	sound("security_switch_relay", Vector3(0, 1.4, 0), -2.0)
	_meter.text = ""
	_show()


func _begin() -> void:
	_mark.show()
	_view.show()
	_look()
	_tell()


func _end() -> void:
	if in_hand >= 0: # The cord goes back where there is room.
		order[order.find(-1)] = in_hand
		in_hand = -1
		sound.call_deferred("security_switch_plug", Vector3(0, LOW, 0), -8.0)
	_mark.hide()
	_view.rest()
	_view.hide()
	_show()


func _tell() -> void:
	var what := "Pull the cord"
	if in_hand >= 0:
		what = "Plug it in" if order[_at] < 0 else "Swap the cords"
	_station.say_hint(HINT % what)


func _on_key(event: InputEvent) -> void:
	var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	if step != 0:
		choose(_at + step)
	elif event.is_action_pressed(&"fire") and not event.is_echo() and _station.is_held():
		work()
	elif event.is_action_pressed(&"forward") and not event.is_echo():
		test()


func choose(jack: int) -> void:
	_at = clampi(jack, 0, LINES - 1)
	sound("click", Vector3(0, LOW, 0), -18.0)
	_look()
	_show()
	_tell()


## Pulls the cord at the chosen jack, or plugs in the one in hand. A cord that is
## already there changes places with it.
func work() -> void:
	var there := order[_at]
	if in_hand < 0 and there < 0:
		return
	order[_at] = in_hand
	in_hand = there
	sound("security_switch_unplug" if order[_at] < 0 else "security_switch_plug", Vector3(LEFT + _at * PITCH, LOW, 0), -4.0)
	_look()
	_show()
	_tell()
	if is_clear():
		sound("security_switch_bell", Vector3(0, 2.0, 0), -8.0)
		_meter.text = "ALL LINES CLEAR"
		_swing(0.8)
		_station.say_hint("Every line shows its own floor.")
		fact("security.lines_clear")
		cleared.emit()


func test() -> void:
	var line := order[_at]
	if line < 0:
		_meter.text = "NO LINE"
		_swing(-0.9)
		sound("click", Vector3(0.8, 1.2, 0), -10.0)
	elif line == _at:
		_meter.text = "%s\nIS CLEAR" % _name(line)
		_swing(0.7)
		sound("security_switch_relay", Vector3(0.8, 1.2, 0), -6.0)
	else:
		_meter.text = "%s\nIS CROSSED WITH %s" % [_name(line), _name(_at)]
		_swing(-0.4)
		sound("security_switch_buzz", Vector3(0.8, 1.2, 0), -14.0)


## What the tester says, for tests.
func reading() -> String:
	return _meter.text


func _swing(to: float) -> void:
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_needle, "rotation:z", -to, 0.35)


func _look() -> void:
	if not _station.in_use():
		return
	if order[_at] < 0:
		_view.rest()
		_view.hide()
	else:
		_view.show()
		_view.show_camera(_lines[order[_at]])


func _show() -> void:
	var x := LEFT + _at * PITCH
	_mark.position = Vector3(x, LOW, 0.0)
	for jack: int in LINES:
		var glass := "#3a2f1c r0.4"
		if order[jack] >= 0:
			glass = "#2fae5c g1.1" if order[jack] == jack else "#d83a18 g1.1"
		_lamps[jack].mesh.surface_set_material(0, Blocks.material(glass))
		if order[jack] >= 0:
			_run_cord(order[jack], Vector3(LEFT + jack * PITCH, LOW, FACE + 0.06))
	if in_hand >= 0:
		_run_cord(in_hand, Vector3(x + 0.03, LOW - 0.02, 0.2))


func _run_cord(line: int, end: Vector3) -> void:
	var start := Vector3(LEFT + line * PITCH, TOP, FACE + 0.05)
	var out := 0.07 + 0.006 * line
	var path := PackedVector3Array()
	var bend: Array[Vector3] = [start, start + Vector3(0, -0.02, out), end + Vector3(0, 0.12, out), end + Vector3(0, 0, 0.03)]
	for i: int in 17:
		var t := i / 16.0
		path.append(bend[0].bezier_interpolate(bend[1], bend[2], bend[3], t))
	_cords[line].mesh = Shapes.tube(path, 0.007, Blocks.material(CORDS[line]), 6)
	_plugs[line].position = end


func capture() -> Dictionary:
	var kept := order.duplicate()
	if in_hand >= 0:
		kept[kept.find(-1)] = in_hand
	return {"order": kept}


func restore(state: Dictionary) -> void:
	var was: Array = state.get("order", [])
	var seen := was.map(func(line: Variant) -> int: return int(line))
	seen.sort()
	if seen == Array(STRAIGHT):
		for i: int in LINES:
			order[i] = int(was[i])
	in_hand = -1
	_show()
