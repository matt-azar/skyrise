extends MoonControlDeck
## The east console: points the big dish and tilts the solar array, both of which
## turn outside. The nearer the dish points to the Earth, the better the
## television and the radio.

const HINT := "[A] [D]  Turn     [W] [S]  Raise and lower     [Space]  Leave"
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
	_wheel = pivot(Vector3(-0.51, 0.0, 0.006), panel)
	MoonControlParts.add(self, "stick_base", Vector3(0, 0, -0.004), _wheel, 1.15)
	var stick := pivot(Vector3(0, 0, 0.012), _wheel)
	stick.name = "Stick"
	MoonControlParts.add(self, "stick", Vector3(0, 0, -0.014), stick, 1.15)
	_hearing = MoonControlMeter.add(self, panel, "EARTH", Vector3(-0.32, 0.02, 0.006), 0.062)
	rounded(Vector3(0.17, 0.045, 0.008), 0.003, Vector3(-0.14, 0.045, 0.008), "#101112 r0.5", panel)
	_where = words("", 0.016, Vector3(-0.14, 0.045, 0.0135), Color("ffc070"), "terminal", panel)
	_lock = MoonControlParts.add(self, "jewel_off", Vector3(-0.19, -0.035, 0.002), panel)
	words("ON THE EARTH", 0.0165, Vector3(-0.115, -0.035, 0.008), Color("eef0ea"), "sign", panel)
	words("EARTH:  174 DEGREES, 10 UP", 0.0165, Vector3(-0.32, -0.118, 0.009), Color("eef0ea"), "sign", panel)
	_station = station("Steer the dish", HINT, Vector3(0.34, 0.26, 0.16), PANEL_AT + Vector3(-0.42, 0.02, 0.04), Vector3(-0.2, 1.42, 0.5), PANEL_AT + Vector3(-0.2, 0.02, 0.0))
	_station.field_of_view = 52.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_processing():
			_station.leave())
	_lever = pivot(Vector3(0.14, -0.02, 0.006), panel)
	MoonControlParts.add(self, "lever", Vector3(0, 0, -0.004), _lever)
	words("FLAT       UP", 0.0165, Vector3(0.14, -0.06, 0.008), Color("eef0ea"), "sign", panel)
	handle("Tilt the solar array", Vector3(0.2, 0.2, 0.1), Vector3(0.14, 0.02, 0.04), func(_who: Player) -> void: tilt_on(), panel).name = "Lever"
	_kilowatts = MoonControlMeter.add(self, panel, "KILOWATTS", Vector3(0.36, 0.02, 0.006), 0.062)
	words("SUN:  11 DEGREES UP", 0.0165, Vector3(0.44, -0.118, 0.009), Color("eef0ea"), "sign", panel)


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
		_lock.mesh = MoonControlParts.mesh("jewel_green" if locked else "jewel_off")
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
