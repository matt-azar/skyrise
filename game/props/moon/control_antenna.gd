extends MoonControlDeck
## The east console: points the big dish and tilts the solar array, both of which
## turn outside. The nearer the dish points to the Earth, the better the
## television and the radio.

const HINT := "[A] [D]  Turn     [W] [S]  Raise and lower     [Space]  Let go"
const SPEED := 24.0
const LOCK := 0.985

var _station: PropStation
var _wheel: Node3D
var _hearing: MoonControlMeter
var _kilowatts: MoonControlMeter
var _where: Label3D
var _lock: MeshInstance3D
var _lever: Node3D
var _was_locked := false


func _make() -> void:
	plate("DISH", Vector2(-0.33, 0.0), Vector2(0.6, 0.32))
	_wheel = pivot(Vector3(-0.51, 0.0, 0.006), panel)
	cylinder(0.055, 0.016, Vector3(0, 0, 0.008), "#4f6256 r0.55", _wheel).rotation.x = PI / 2.0
	var stick := pivot(Vector3(0, 0, 0.012), _wheel)
	stick.name = "Stick"
	cylinder(0.008, 0.07, Vector3(0, 0, 0.035), "#b4b9bb r0.38 m0.75", stick).rotation.x = PI / 2.0
	ball(0.02, Vector3(0, 0, 0.075), "#d2571e r0.5", stick)
	_hearing = MoonControlMeter.add(self, panel, "EARTH", Vector3(-0.32, 0.02, 0.006), 0.062)
	rounded(Vector3(0.17, 0.045, 0.008), 0.003, Vector3(-0.14, 0.045, 0.008), "#101112 r0.5", panel)
	_where = words("", 0.016, Vector3(-0.14, 0.045, 0.0135), Color("ffc070"), "terminal", panel)
	_lock = ball(0.012, Vector3(-0.19, -0.035, 0.008), MoonControlToggle.DARK, panel)
	words("ON THE EARTH", 0.0165, Vector3(-0.115, -0.035, 0.008), Color("eef0ea"), "sign", panel)
	words("174 and 10. every time. - Peg", 0.024, Vector3(-0.32, -0.118, 0.009), Color("ffe9a8"), "hand", panel)
	_station = station("Steer the dish", HINT, Vector3(0.34, 0.26, 0.16), PANEL_AT + Vector3(-0.42, 0.02, 0.04), Vector3(-0.2, 1.42, 0.5), PANEL_AT + Vector3(-0.2, 0.02, 0.0))
	_station.field_of_view = 52.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_processing():
			_station.leave())
	plate("SOLAR ARRAY", Vector2(0.33, 0.0), Vector2(0.6, 0.32))
	_lever = pivot(Vector3(0.14, -0.02, 0.006), panel)
	box(Vector3(0.012, 0.09, 0.012), Vector3(0, 0.04, 0.02), "#b4b9bb r0.38 m0.75", _lever)
	ball(0.017, Vector3(0, 0.088, 0.02), "#d2571e r0.5", _lever)
	cylinder(0.026, 0.02, Vector3.ZERO, "#101112 r0.5", _lever).rotation.x = PI / 2.0
	words("FLAT       UP", 0.0165, Vector3(0.14, -0.06, 0.008), Color("eef0ea"), "sign", panel)
	handle("Tilt the solar array", Vector3(0.2, 0.2, 0.1), Vector3(0.14, 0.02, 0.04), func(_who: Player) -> void: tilt_on(), panel).name = "Lever"
	_kilowatts = MoonControlMeter.add(self, panel, "KILOWATTS", Vector3(0.36, 0.02, 0.006), 0.062)
	words("sun is 11 degrees up.\nyou do the sum. - Ed", 0.021, Vector3(0.47, -0.11, 0.009), Color("ffe9a8"), "hand", panel)


## The next notch: flat, a third, nearly up, straight up.
func tilt_on() -> void:
	if net == null:
		return
	const NOTCHES: Array[float] = [0.0, 38.0, 79.0, 90.0]
	var next := 0
	for i: int in NOTCHES.size():
		if net.array_goal >= NOTCHES[i] - 0.5:
			next = (i + 1) % NOTCHES.size()
	net.tilt(NOTCHES[next])
	sound("moon_control_toggle", PANEL_AT, -4.0, 0.7)


func _on_changed(_what: StringName) -> void:
	var good := net.hearing()
	_hearing.point(good * 0.94)
	_kilowatts.point(net.power() / 13.5)
	_where.text = "%03d.%d   %02d.%d" % [int(net.dish.x), int(net.dish.x * 10.0) % 10, int(net.dish.y), int(net.dish.y * 10.0) % 10]
	_lever.rotation.z = lerpf(0.9, -0.9, net.array_goal / 90.0)
	var locked := good > LOCK
	if locked != _was_locked:
		_was_locked = locked
		_lock.mesh.surface_set_material(0, Blocks.material("#7dff9a g2.2" if locked else MoonControlToggle.DARK))
		if locked and net.is_processing():
			sound("moon_control_tone", PANEL_AT, -8.0)
			MoonBase.enter(self, "dish")


func _process(delta: float) -> void:
	if not _station.in_use() or net == null:
		return
	var push := _station.stick()
	var stick := _wheel.get_node(^"Stick") as Node3D
	stick.rotation = Vector3(push.y * 0.35, push.x * 0.35, 0)
	if push != Vector2.ZERO:
		var fine := 0.25 if Input.is_action_pressed(&"sprint") else 1.0
		var goal := net.dish_goal + Vector2(push.x, -push.y * 0.6) * SPEED * fine * delta
		if absf(wrapf(goal.x - net.dish.x, -180.0, 180.0)) < 4.0 and absf(goal.y - net.dish.y) < 4.0: # The dish is slow, and the stick waits for it.
			net.steer(goal)
