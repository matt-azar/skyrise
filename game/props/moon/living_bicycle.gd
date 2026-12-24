extends Prop
## The exercise bicycle, bolted to the deck. Its dial counts the miles home. Facing +Z; the frame is
## in the data.

const HOME := 238900.0
const CRANK := Vector3(0, 0.36, 0.06)
const FLY := Vector3(0, 0.36, 0.5)
const DIAL := Vector3(0, 1.16, 0.5)

var miles := 1131.4

var _station: PropStation
var _cranks: Node3D
var _wheel: Node3D
var _needle: Node3D
var _count: Label3D
var _speed := 0.0 # Miles an hour.
var _turn := 0.0
var _last := 0
var _whir: AudioStreamPlayer3D
var _said := false


func _ready() -> void:
	remember()
	_cranks = pivot(CRANK)
	cylinder(0.075, 0.012, Vector3(0.05, 0, 0), "#b4b9bb r0.3 m0.8", _cranks).rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.05, 0, 0), Vector3(side * 0.09, side * 0.17, 0)], 0.01, "#b4b9bb r0.3 m0.8", _cranks)
		var pedal := pivot(Vector3(side * 0.14, side * 0.17, 0), _cranks)
		pedal.name = "Pedal%d" % (1 if side > 0.0 else 0)
		rounded(Vector3(0.1, 0.022, 0.08), 0.008, Vector3.ZERO, "#2a2d2e r0.8", pedal)
	_wheel = pivot(FLY)
	lathe([Vector2(0.18, 0), Vector2(0.24, 0.003), Vector2(0.245, 0.012), Vector2(0.245, 0.034), Vector2(0.24, 0.043), Vector2(0.18, 0.046)], Vector3(0.023, 0, 0), "#e9ebe5 r0.3", _wheel).rotation.z = PI / 2.0
	for i: int in 5:
		var spoke := pivot(Vector3.ZERO, _wheel)
		spoke.rotation.x = i * TAU / 5.0
		box(Vector3(0.02, 0.2, 0.03), Vector3(0, 0.1, 0), "#d2571e r0.4", spoke)
	cylinder(0.04, 0.06, Vector3.ZERO, "#b4b9bb r0.3 m0.8", _wheel).rotation.z = PI / 2.0
	var face := pivot(DIAL)
	face.rotation = Vector3(-0.9, PI, 0)
	cylinder(0.09, 0.05, Vector3(0, 0, -0.026), "#8fa392 r0.45", face).rotation.x = PI / 2.0
	cylinder(0.08, 0.002, Vector3(0, 0, 0.0005), "#f0ece0 r0.6", face).rotation.x = PI / 2.0
	for i: int in 7:
		var angle := lerpf(2.1, -2.1, i / 6.0)
		words(str(i * 5), 0.013, Vector3(-sin(angle), cos(angle), 0) * 0.062 + Vector3(0, 0, 0.003), Color("22262a"), "sign", face)
	words("M.P.H.", 0.009, Vector3(0, 0.026, 0.003), Color("22262a"), "sign", face)
	_count = words("", 0.013, Vector3(0, -0.03, 0.003), Color("a8321e"), "typed", face)
	_needle = pivot(Vector3(0, 0, 0.004), face)
	box(Vector3(0.0025, 0.055, 0.001), Vector3(0, 0.022, 0), "#d2571e r0.4", _needle)
	ball(0.011, Vector3(0.15, 1.1, 0.4), "#b4b9bb r0.2 m0.9")
	handle("Ring the bell", Vector3(0.08, 0.08, 0.08), Vector3(0.15, 1.1, 0.4), func(_player: Player) -> void: _ring())
	_whir = loop("loop_moon_living_wheel", FLY, -30.0, 8.0)
	_station = station("Ride the bicycle", "[W]  Pedal   [Q]  Ring the bell   [Esc]  Get off", Vector3(0.36, 0.3, 0.5), Vector3(0, 0.98, -0.18), Vector3(0, 1.6, -0.14), Vector3(0, 1.02, 0.9))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"extra"):
			_ring())
	_station.began.connect(func() -> void: set_process(true))
	set_process(false)
	_show()


func capture() -> Variant:
	return miles


func restore(state: Variant) -> void:
	miles = float(state)
	_show()


func _ring() -> void:
	sound("moon_living_bell", Vector3(0.15, 1.1, 0.4), -8.0)


func _process(delta: float) -> void:
	var push := maxf(-_station.stick().y, 0.0)
	if _station.is_held():
		push = 1.0
	_speed = move_toward(_speed, push * 26.0, delta * (7.0 if push > 0.0 else 4.0))
	_turn += _speed * 0.42 * delta
	miles += _speed / 3600.0 * delta * 60.0 # A generous dial.
	_cranks.rotation.x = _turn
	for i: int in 2:
		(_cranks.get_node("Pedal%d" % i) as Node3D).rotation.x = -_turn
	_wheel.rotation.x = _turn * 3.2
	var beat := floori(_turn / PI)
	if beat != _last:
		_last = beat
		sound("moon_living_pedal", CRANK, -20.0, randf_range(0.95, 1.05))
	if _speed > 0.2 and not _whir.playing:
		_whir.play()
	_whir.volume_db = linear_to_db(clampf(_speed / 40.0, 0.001, 1.0))
	_whir.pitch_scale = 0.6 + _speed / 40.0
	_show()
	if _station.in_use():
		var sway := sin(_turn) * 0.012 * clampf(_speed / 12.0, 0.0, 1.0)
		_station.aim(global_transform * Transform3D(Basis.looking_at(Vector3(0, -0.5, 1.0)).rotated(Vector3.BACK, sway), Vector3(sway, 1.6 + absf(sway) * 0.5, -0.14)))
	if _speed > 20.0 and not _said:
		_said = true
		Captions.say(self, "%s miles to go. At this rate, about a year." % _grouped(HOME - miles))
	if _speed <= 0.01 and not _station.in_use():
		_whir.stop()
		set_process(false)


func _show() -> void:
	_needle.rotation.z = lerpf(2.1, -2.1, clampf(_speed / 30.0, 0.0, 1.0))
	_count.text = _grouped(HOME - miles) + "\nMI. HOME"


func _grouped(amount: float) -> String:
	var whole := roundi(amount)
	return "%d,%03d" % [whole / 1000, whole % 1000]
