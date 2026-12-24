extends Prop
## A sloping desk in the control room: three live gauges, a row of switches with
## lamps, and a telegraph to ring the halls below.

const ORDERS: Array[String] = ["STOP", "STAND BY", "SLOW", "HALF", "FULL"]
const TILT := -21.0

var order := 1
var on: Array[bool] = [true, false, true, true, false, true]

var _dials: Array[PlantDial] = []
var _switches: Array[Node3D] = []
var _lamps: Array[MeshInstance3D] = []
var _pointer: Node3D
var _echo: Node3D
var _works: PlantWorks


func _ready() -> void:
	remember()
	_works = PlantWorks.of(self)
	var top := pivot(Vector3(0, 0.98, 0.02))
	top.rotation_degrees.x = -90.0 - TILT
	var made := BowlingAssembly.new()
	for i: int in 3:
		var dial := PlantKit.dial(top, Vector3(-1.2 + i * 0.42, 0.05, 0.005), 0.15, ["STEAM", "SPEED", "LOAD"][i], [0, 50, 100], Vector2(0.6, 0.85))
		_dials.append(dial)
	made.box(Vector3(0.98, 0.42, 0.01), Vector3(0.25, 0.04, 0.0), "#151716 r0.42")
	for i: int in 6:
		var x := -0.15 + i * 0.16
		made.cylinder(0.022, 0.012, Vector3(x, -0.05, 0.01), PlantKit.BRASS, Vector3(90, 0, 0), 12)
		var lever := pivot(Vector3(x, -0.05, 0.012), top)
		var stick := BowlingAssembly.new()
		stick.cylinder(0.006, 0.07, Vector3(0, 0, 0.035), PlantKit.STEEL, Vector3(90, 0, 0), 8)
		stick.ball(Vector3.ONE * 0.024, Vector3(0, 0, 0.07), PlantKit.CREAM, Vector3.ZERO, 8)
		part(stick.build(), Vector3.ZERO, lever)
		_switches.append(lever)
		_lamps.append(part(Shapes.sphere(Vector3.ONE * 0.036, null, 10), Vector3(x, 0.12, 0.012), top))
		handle("Switch", Vector3(0.15, 0.3, 0.12), Vector3(x, 0.02, 0.05), func(_player: Player) -> void: _flip(i), top)
	part(made.build(), Vector3.ZERO, top)
	_build_telegraph()
	for i: int in 6:
		_show(i)


func capture() -> Variant:
	return {"order": order, "on": on.duplicate()}


func restore(state: Variant) -> void:
	order = int(state.order)
	on.assign(state.on)
	for i: int in 6:
		_show(i)
	_pointer.rotation.z = _turn()
	_echo.rotation.z = _turn()


func _build_telegraph() -> void:
	var made := BowlingAssembly.new()
	var at := Vector3(1.18, 1.42, 0.02)
	made.lathe([Vector2(0.1, 0), Vector2(0.07, 0.03), Vector2(0.04, 0.2), Vector2(0.04, 0.38)], Vector3(1.18, 0.95, 0.02), PlantKit.BRASS)
	made.cylinder(0.24, 0.12, at, PlantKit.BRASS, Vector3(90, 0, 0), 32)
	made.cylinder(0.215, 0.125, at, PlantKit.FACE, Vector3(90, 0, 0), 32)
	for i: int in ORDERS.size():
		var a := (2 - i) * 0.72
		made.text(ORDERS[i], 0.03, at + Vector3(-sin(a), cos(a), 0) * 0.155 + Vector3(0, 0, 0.064), "#231a14 r0.6", "bold", Vector3(0, 0, rad_to_deg(a)))
	part(made.build(), Vector3.ZERO)
	_echo = pivot(at + Vector3(0, 0, 0.067))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.01, 0), Vector2(0.01, 0), Vector2(0, 0.12)]), 0.003, Blocks.material("#8a2015 r0.5")), Vector3.ZERO, _echo)
	_pointer = pivot(at + Vector3(0, 0, 0.074))
	var arm := BowlingAssembly.new()
	arm.box(Vector3(0.018, 0.3, 0.012), Vector3(0, 0.14, 0), PlantKit.BRASS)
	arm.ball(Vector3.ONE * 0.045, Vector3(0, 0.3, 0.01), "#6e1a12 r0.3")
	arm.cylinder(0.03, 0.02, Vector3.ZERO, PlantKit.BRASS, Vector3(90, 0, 0), 12)
	part(arm.build(), Vector3.ZERO, _pointer)
	_pointer.rotation.z = _turn()
	_echo.rotation.z = _turn()
	handle("Ring the halls", Vector3(0.52, 0.6, 0.2), at, _ring)


func _turn() -> float:
	return (2 - order) * 0.72


## Sends the next order down, and waits for someone to answer it.
func _ring(_player: Player) -> void:
	order = (order + 1) % ORDERS.size()
	sound("plant_detent", Vector3(1.18, 1.4, 0), -2.0)
	sound("bowling_bell", Vector3(1.18, 1.4, 0), -12.0, 1.3)
	create_tween().tween_property(_pointer, "rotation:z", _turn(), 0.25)
	Captions.say(self, ORDERS[order].capitalize())
	var asked := order
	await get_tree().create_timer(2.2, false).timeout
	if order == asked:
		create_tween().tween_property(_echo, "rotation:z", _turn(), 0.3)
		sound("bowling_bell", Vector3(1.18, 1.4, 0), -18.0, 1.1)
		if randf() < 0.4:
			Captions.say(self, "The answer comes back from the halls. The red hand moves by itself.")


func _flip(i: int) -> void:
	on[i] = not on[i]
	sound("plant_relay", Vector3(-0.15 + i * 0.16, 1.0, 0.1), -10.0)
	_show(i)


func _show(i: int) -> void:
	_switches[i].rotation.x = -0.45 if on[i] else 0.45
	var lit := on[i] and _works.basement.power()
	_lamps[i].material_override = Blocks.material((["#ffb14a", "#66d07a", "#ff5a3a"][i % 3] + " r0.4 g2.6") if lit else "#3a2c1c r0.25")


func _process(delta: float) -> void:
	if not PlantKit.is_near(self, 12.0):
		return
	_dials[0].follow(_works.pressure, delta)
	_dials[1].follow(_works.speed * 0.8, delta, 0.003)
	_dials[2].follow(0.55 * _works.speed if _works.basement.power() else 0.0, delta)
	if Engine.get_process_frames() % 30 == 0:
		for i: int in 6:
			_show(i)
