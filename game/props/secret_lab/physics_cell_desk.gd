class_name LabPhysicsCellDesk
extends Prop
## The desk at the test cell's window. The dial sets Sample 9's power, a row of lamps
## remembers what has hung still, and a chart on the wall gets a dot for each.

const SLOPE := deg_to_rad(-62.0)
const CHART := Vector3(1.75, 1.56, -0.265)
const CHART_WIDE := 0.66

var station_at_desk: PropStation

var _cell: LabPhysicsCell
var _dial: Node3D
var _amps: Node3D
var _knob: Node3D
var _lamps: Dictionary[String, MeshInstance3D] = {}
var _dots: Dictionary[String, MeshInstance3D] = {}
var _spoken := ""


func _ready() -> void:
	var top := pivot(Vector3(0, 0.88, -0.02))
	top.rotation.x = SLOPE
	_dial = LabPhysicsKit.dial(self, "setting", 0.115, Vector3(0, 0.005, 0), top)
	_amps = LabPhysicsKit.dial(self, "amps", 0.07, Vector3(-0.24, 0.03, 0), top)
	_knob = pivot(Vector3(0.23, 0.0, 0.0), top)
	var wheel := lathe([Vector2(0, 0), Vector2(0.058, 0), Vector2(0.06, 0.018), Vector2(0.044, 0.024), Vector2(0.04, 0.045), Vector2(0, 0.048)] as Array[Vector2], Vector3.ZERO, "#17130f r0.3", _knob)
	wheel.rotation.x = PI / 2.0
	box(Vector3(0.006, 0.05, 0.003), Vector3(0, 0.03, 0.046), "#e9e4d2 r0.5", _knob)
	LabPhysicsKit.label(self, "SETTING", 0.018, Vector3(0.23, -0.088, 0.004), top)
	var i := 0
	for id: String in LabPhysicsCell.THINGS:
		var at := Vector3(0.42 + 0.27 * (i / 4), 0.075 - 0.046 * (i % 4), 0.006)
		_lamps[id] = ball(0.011, at, "#4a3412 r0.3", top)
		var title := LabPhysicsKit.label(self, String(LabPhysicsCell.THINGS[id][0]).to_upper(), 0.017, at + Vector3(0.024, 0, -0.002), top)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_dots[id] = _dot(id)
		i += 1
	LabPhysicsKit.panel(self, "chart", CHART_WIDE, CHART)
	station_at_desk = station("Work the sample", "[W] [S]  Setting up, down      [A] [D]  Fine      [Space]  Home      [Esc]  Step back",
			Vector3(1.0, 0.4, 0.5), Vector3(0.1, 0.95, 0.08), Vector3(-0.34, 1.74, 0.74), Vector3(-0.2, 1.36, -0.5))
	station_at_desk.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and station_at_desk._armed:
			_go_home())
	station_at_desk.began.connect(func() -> void: set_process(true))
	var button := handle("Press HOME", Vector3(0.1, 0.12, 0.1), Vector3(-0.46, 0.93, 0.04), func(_by: Player) -> void: _go_home())
	button.name = "Home"
	var cap := cylinder(0.026, 0.02, Vector3(-0.46, 0.0, 0.008), "#c8402c r0.35", top)
	cap.rotation.x = PI / 2.0
	LabPhysicsKit.label(self, "HOME", 0.018, Vector3(-0.46, -0.05, 0.004), top)
	set_process(false)
	FloorManager.when_complete(_find)


func _find() -> void:
	_cell = get_tree().get_first_node_in_group(LabPhysicsCell.GROUP) as LabPhysicsCell
	if _cell == null:
		station_at_desk.enabled = false
		return
	_cell.changed.connect(_show)
	_cell.found_one.connect(func(_id: String) -> void: _show())
	_show()


## Where a thing goes on the chart: along by its weight, up by its setting. See tools/assets/lab_physics.py.
func _dot(id: String) -> MeshInstance3D:
	var scale_to := CHART_WIDE / 384.0
	var x := 48.0 + (log(float(LabPhysicsCell.THINGS[id][1])) / log(10.0) + 3.0) * 304.0 / 5.0
	var y := 28.0 + 244.0 * (1.0 - float(LabPhysicsCell.THINGS[id][2]) / 100.0)
	var at := CHART + Vector3((x - 192.0) * scale_to, (160.0 - y) * scale_to, 0.002)
	var dot := cylinder(0.0075, 0.002, at, "#2c3f7a r0.8")
	dot.rotation.x = PI / 2.0
	dot.hide()
	return dot


## For pictures.
func demo(to: float) -> void:
	_cell.demo(to)
	_show()


func _go_home() -> void:
	sound("lab_physics_switch", Vector3(-0.46, 0.93, 0), -6.0)
	if _cell != null:
		_cell.home()


func _process(delta: float) -> void:
	if _cell == null:
		return
	if station_at_desk.in_use():
		var stick := station_at_desk.stick()
		var by := (-stick.y * 11.0 + stick.x * 2.4) * delta
		if by != 0.0:
			var before := floori(_cell.setting / 2.0)
			_cell.turn(by)
			if floori(_cell.setting / 2.0) != before:
				sound("lab_physics_count", Vector3(0.23, 0.93, 0), -20.0, 0.7)
		_speak()
	elif not _cell.is_physics_processing():
		set_process(false)
	LabPhysicsKit.point(_dial, _cell.power / 100.0)
	LabPhysicsKit.point(_amps, _cell.power / 120.0 + 0.02 * sin(_cell.power * 3.0) * signf(_cell.power))
	_knob.rotation.z = -deg_to_rad(_cell.setting * 2.7)


## Says what hangs still, along the bottom.
func _speak() -> void:
	var id := _cell.floating()
	if id == _spoken:
		return
	_spoken = id
	if not id.is_empty():
		Captions.say(self, "Setting %d. The %s is weightless." % [roundi(_cell.power), String(LabPhysicsCell.THINGS[id][0]).trim_prefix("Dr. Vail's ").to_lower()], 3.0)


func _show() -> void:
	for id: String in _lamps:
		var known := id in _cell.found
		_lamps[id].material_override = Blocks.material("#ffb347 g2") if known else null
		_dots[id].visible = known
	set_process(true)
