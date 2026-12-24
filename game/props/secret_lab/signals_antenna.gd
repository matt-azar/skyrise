class_name LabSignalsAntenna
extends Prop
## The antenna's handwheels, a model of it that turns as it does, and the crosshair on
## the chart over the console.

const SPEED := Vector2(26.0, 17.0) # Degrees a second
const FINE := 0.22
## From this prop's origin to the middle of the chart, and the chart's drawn part.
const CHART := Vector3(0.75, 2.42, -0.40)
const CHART_SIZE := Vector2(2.9, 1.45)
const CHART_LEFT := 70.0 / 2048.0
const CHART_RIGHT := 1978.0 / 2048.0
const CHART_TOP := 90.0 / 1024.0
const CHART_BOTTOM := 944.0 / 1024.0
const DISH := Vector3(0, 1.16, -0.3)
const SETTLE := 0.35

var _net: LabSignals
var _station: PropStation
var _wheels: Array[Node3D] = []
var _figures: Array[Label3D] = []
var _dish: Node3D
var _needle: Node3D
var _cross: Node3D
var _bars: Array[MeshInstance3D] = []
var _pins: Dictionary[String, MeshInstance3D] = {}
var _lamps: Array[MeshInstance3D] = []
var _motor: AudioStreamPlayer3D
var _still := 0.0
var _swing := 0.0
var _stow: Tween
var _shown := Vector2(-1, -1)


func _ready() -> void:
	var slope := LabSignalsKit.plane(self, LabSignalsKit.SLOPE)
	part(LabSignalsKit.panel("antenna_slope"), Vector3.ZERO, slope)
	for x: float in [-0.44, 0.44]:
		_wheels.append(LabSignalsKit.wheel(self, Vector3(x, -0.025, 0.004), 0.098, slope))
	for x: float in [-0.1, 0.1]:
		_figures.append(LabSignalsKit.digits(self, "", 0.05, Vector3(x, 0.082, 0.003), slope))
	_build_top()
	_build_chart()
	_motor = loop("loop_lab_signals_motor", DISH, -14.0, 9.0)
	_station = station("Turn the antenna", "[A] [D]  Bearing     [W] [S]  Height     [Shift]  Slowly     [Q]  Go to the receiver",
			Vector3(1.4, 0.42, 0.24), Vector3(0, 0.98, 0.0), Vector3(0.42, 1.72, 1.55), Vector3(0.42, 1.78, -0.35))
	_station.field_of_view = 78.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"extra"):
			_go_to_receiver())
	_station.began.connect(func() -> void:
		if _stow != null:
			_stow.kill())
	var stow_button := LabSignalsKit.button(self, Vector3(0, -0.095, 0.002), 0.021, "#8d8b80 r0.4", slope)
	var stow := handle("Stow the antenna", Vector3(0.09, 0.07, 0.1), Vector3(0, -0.095, 0.15), func(_player: Player) -> void:
		LabSignalsKit.push(stow_button)
		sound("lab_signals_button", Vector3(0, 1, 0.1), -6.0)
		_go(Vector2(180.0, 84.0)), slope)
	stow.name = "Stow"
	set_process(false)
	FloorManager.when_complete(_connect)


func _build_top() -> void:
	# Two instruments, and between them the antenna in small.
	for x: float in [-0.52, 0.52]:
		part(LabSignalsKit.panel("meter" if x < 0.0 else "beam"), Vector3(x, 1.29, -0.2185))
	_needle = pivot(Vector3(-0.52, 1.235, -0.214))
	box(Vector3(0.0025, 0.105, 0.0015), Vector3(0, 0.0525, 0), "#8f1f5c r0.5", _needle)
	for x: float in [0.485, 0.545]:
		var lens := ball(0.012, Vector3(x, 1.285, -0.216), LabSignalsKit.DARK)
		_lamps.append(lens)
	_dish = pivot(DISH + Vector3(0, 0.155, 0))
	var bowl: Array[Vector2] = []
	for i: int in 9:
		var r := 0.012 + 0.133 * i / 8.0
		bowl.append(Vector2(r, r * r * 2.6))
	for i: int in 9:
		var r := 0.142 * (8 - i) / 8.0
		bowl.append(Vector2(r, r * r * 2.6 + 0.003))
	var head := pivot(Vector3(0, 0, 0.02), _dish)
	head.rotation.x = PI / 2.0
	lathe(bowl, Vector3.ZERO, "#d9d6c8 r0.4 m0.3", head)
	for i: int in 3:
		var turn := TAU * i / 3.0
		tube([Vector3(cos(turn) * 0.125, 0.041, sin(turn) * 0.125), Vector3(0, 0.125, 0)], 0.0018, "#7f8486 r0.4 m0.8", head)
	cylinder(0.009, 0.02, Vector3(0, 0.125, 0), "#a81f6b r0.5", head)
	for i: int in 8:
		var rib := pivot(Vector3.ZERO, head)
		rib.rotation.y = TAU * i / 8.0
		box(Vector3(0.0015, 0.0015, 0.12), Vector3(0, 0.022, 0.075), "#7f8486 r0.4 m0.8", rib).rotation.x = -0.36
	box(Vector3(0.05, 0.05, 0.04), Vector3(0, 0, -0.005), "#7f8486 r0.4 m0.8", _dish)


func _build_chart() -> void:
	_cross = pivot(CHART + Vector3(0, 0, 0.012))
	_bars.append(box(Vector3(0.004, _span().y, 0.002), Vector3.ZERO, "#ffb347 g1.6", _cross))
	_bars.append(box(Vector3(_span().x, 0.004, 0.002), Vector3.ZERO, "#ffb347 g1.6", _cross))
	var ring: Array[Vector3] = []
	for i: int in 33:
		ring.append(Vector3(cos(TAU * i / 32.0), sin(TAU * i / 32.0), 0) * 0.075)
	_bars.append(tube(ring, 0.0035, "#ffb347 g2", _cross))


static func _span() -> Vector2:
	return Vector2(CHART_RIGHT - CHART_LEFT, CHART_BOTTOM - CHART_TOP) * CHART_SIZE


## Where a place in the sky is on the chart, from its middle.
func _on_chart(at: float, up: float) -> Vector2:
	var u := lerpf(CHART_LEFT, CHART_RIGHT, (at - 90.0) / 180.0)
	var v := lerpf(CHART_BOTTOM, CHART_TOP, up / 90.0)
	return Vector2(u - 0.5, 0.5 - v) * CHART_SIZE


func _connect() -> void:
	_net = LabSignals.of(self)
	if _net == null:
		return
	_net.changed.connect(func(what: StringName) -> void:
		if what in [&"tapes", &"sent"]:
			_show_pins())
	_show_pins()
	_show(Vector2(_net.bearing, _net.height))
	set_process(true)


## Points at a source, for a picture.
func aim(id: String) -> void:
	_net.show_source(id)


## A lamp in the chart for each source that has been taped, and a white one once answered.
func _show_pins() -> void:
	for one: Dictionary in _net.sources():
		var id: String = one.id
		if not _net.tapes.has(id) or String(id) == LabSignals.NOISE:
			continue
		if not _pins.has(id):
			var spot := _on_chart(one.bearing, one.height)
			_pins[id] = ball(0.014, CHART + Vector3(spot.x, spot.y, 0.008), "#ffb347 g2")
		LabSignalsKit.paint(_pins[id], "#f4f0e0 g2.5" if id in _net.answered_to else "#ffb347 g2")


## Drives the antenna to a place by itself.
func _go(to: Vector2) -> void:
	if _stow != null:
		_stow.kill()
	var from := Vector2(_net.bearing, _net.height)
	_stow = create_tween()
	_stow.tween_method(func(at: Vector2) -> void: _net.steer(at - Vector2(_net.bearing, _net.height)), from, to, maxf(from.distance_to(to) / 34.0, 0.1))


func _go_to_receiver() -> void:
	var player := _station.player
	var receiver := get_tree().get_first_node_in_group(LabSignalsReceiver.GROUP) as LabSignalsReceiver
	if receiver != null:
		_station.leave()
		receiver.desk.use(player)


func _process(delta: float) -> void:
	if not _net.is_near():
		if _motor.playing:
			_motor.stop()
		return
	var stick := _station.stick()
	if stick != Vector2.ZERO:
		var pace := delta * (FINE if Input.is_action_pressed(&"sprint") else 1.0)
		_net.steer(Vector2(stick.x * SPEED.x, -stick.y * SPEED.y) * pace)
	var here := Vector2(_net.bearing, _net.height)
	var moving := not here.is_equal_approx(_shown)
	_still = 0.0 if moving else _still + delta
	if moving:
		_show(here)
	if _motor.playing != (_still < SETTLE):
		_motor.playing = _still < SETTLE
		LabSignalsKit.paint(_lamps[0], "#ffb347 g2" if _motor.playing else LabSignalsKit.DARK)
	var strong := 0.0
	for one: Dictionary in _net.sources():
		strong = maxf(strong, _net.beam(one))
	_swing = lerpf(_swing, strong * 0.92 + 0.02 * sin(_net.clock * 5.3) + 0.03, 1.0 - exp(-7.0 * delta))
	_needle.rotation.z = deg_to_rad(50.0 - 100.0 * _swing)


func _show(here: Vector2) -> void:
	_shown = here
	_figures[0].text = "%05.1f" % here.x
	_figures[1].text = "%04.1f" % here.y
	_wheels[0].rotation.z = deg_to_rad(180.0 - here.x)
	_wheels[1].rotation.z = deg_to_rad(135.0 - here.y * 3.0)
	var spot := _on_chart(here.x, here.y)
	_bars[0].position.x = spot.x
	_bars[1].position.y = spot.y
	_bars[2].position = Vector3(spot.x, spot.y, 0)
	# The model points where the real one does.
	var way := Vector3(0, 0, -1).rotated(Vector3.RIGHT, deg_to_rad(here.y)).rotated(Vector3.UP, -deg_to_rad(here.x))
	_dish.global_basis = Basis.looking_at(-way, Vector3.UP if here.y < 88.0 else Vector3(0, 0, -1))
	LabSignalsKit.paint(_lamps[1], "#7dffa0 g2" if not _net.target().is_empty() else LabSignalsKit.DARK)
