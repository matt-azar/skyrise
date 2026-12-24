extends Prop
## The contest wheel. Every space wins something.

const PRIZES: Array[Dictionary] = [
	{"name": "A TOASTER", "slip": "One toaster.\nCollect it at the\nfront desk, 9 to 5."},
	{"name": "DEDICATION", "slip": "One dedication on the air.\nPlease answer the phone\nat the front desk.", "calls": true},
	{"name": "TWO TICKETS", "slip": "Admit two.\nThe Quartet, Live.\nThursday, 9 PM."},
	{"name": "UMBRELLA", "slip": "One umbrella.\nCollect it at the\nfront desk, 9 to 5."},
	{"name": "A MUG", "slip": "One mug.", "mug": true},
	{"name": "A RECORD", "slip": "One long-playing record.\nCollect it at the\nfront desk, 9 to 5."},
	{"name": "SPIN AGAIN", "slip": "", "again": true},
	{"name": "A POSTER", "slip": "One station poster.\nCollect it at the\nfront desk, 9 to 5."},
]
const RIM := 0.62
const MIDDLE := Vector3(0, 1.38, 0.13)
const COLORS: Array[String] = ["#b8532a r0.5", "#e8dcc0 r0.5", "#1f4a4c r0.5", "#d89a3c r0.5"]

var _wheel: Node3D
var _flap: Node3D
var _speed := 0.0
var _pin := 0
var _by: Player


func _ready() -> void:
	_wheel = pivot(MIDDLE)
	var count := PRIZES.size()
	for i: int in count:
		var outline := PackedVector2Array([Vector2.ZERO])
		for step: int in 7:
			outline.append(Vector2.from_angle(PI / 2.0 - TAU * (i - 0.5 + step / 6.0) / count) * RIM)
		part(Shapes.prism(outline, 0.03, Blocks.material(COLORS[i % 4])), Vector3.ZERO, _wheel)
		var spoke := pivot(Vector3.ZERO, _wheel)
		spoke.rotation.z = -TAU * i / count
		var label := words(PRIZES[i].name, 0.062, Vector3(0, 0.37, 0.017), Color("3a1c0c") if i % 4 in [1, 3] else Color("f4e8cc"), "round", spoke)
		label.rotation.z = -PI / 2.0
		var peg := pivot(Vector3.ZERO, _wheel)
		peg.rotation.z = -TAU * (i + 0.5) / count
		cylinder(0.009, 0.05, Vector3(0, RIM - 0.035, 0.035), "chrome", peg).rotation.x = PI / 2.0
	var tyre := lathe([Vector2(RIM - 0.01, -0.022), Vector2(RIM + 0.03, -0.022), Vector2(RIM + 0.035, 0.0), Vector2(RIM + 0.03, 0.026), Vector2(RIM - 0.01, 0.026)], Vector3.ZERO, "#4a2a18 r0.35", _wheel)
	tyre.rotation.x = PI / 2.0
	var hub := lathe([Vector2(0.09, 0), Vector2(0.085, 0.02), Vector2(0.03, 0.04), Vector2(0, 0.042)], Vector3(0, 0, 0.012), "#d0a850 r0.25 m0.9", _wheel)
	hub.rotation.x = PI / 2.0
	_flap = pivot(MIDDLE + Vector3(0, RIM + 0.09, 0.05))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.035, 0.03), Vector2(0.035, 0.03), Vector2(0, -0.12)]), 0.012, Blocks.material("#c02818 r0.4")), Vector3.ZERO, _flap)
	ball(0.014, Vector3(0, 0.01, 0.01), "chrome", _flap)
	handle("Spin the wheel", Vector3(1.3, 1.3, 0.12), MIDDLE, func(player: Player) -> void: spin(randf_range(9.0, 13.0), player))
	words("EVERYBODY\nWINS", 0.065, Vector3(0, 0.46, 0.068), Color("8a3018"), "round")
	set_process(false)


func spin(speed: float, by: Player) -> void:
	if _speed > 0.0:
		return
	_by = by
	_speed = speed
	sound("page", MIDDLE, -8.0, 0.7)
	set_process(true)


## Which prize is under the pointer.
func showing() -> int:
	return posmod(roundi(_wheel.rotation.z / TAU * PRIZES.size()), PRIZES.size())


func _process(delta: float) -> void:
	_wheel.rotation.z += _speed * delta
	var pin := floori(_wheel.rotation.z / TAU * PRIZES.size() + 0.5)
	if pin != _pin:
		_pin = pin
		sound("radio_wheel_tick", MIDDLE + Vector3(0, RIM, 0), -9.0, randf_range(0.95, 1.05))
		_flap.rotation.z = 0.5
	_flap.rotation.z = lerpf(_flap.rotation.z, 0.0, 1.0 - exp(-18.0 * delta))
	_speed -= delta * (0.9 + _speed * 0.42)
	if _speed <= 0.0:
		_speed = 0.0
		_flap.rotation.z = 0.0
		set_process(false)
		_win(PRIZES[showing()])


func _win(prize: Dictionary) -> void:
	fact("radio_wheel")
	if prize.has("again"):
		Captions.say(self, "Spin again. You have won another spin.")
		return
	sound("right", MIDDLE, -14.0)
	Captions.say(self, "You win: %s." % String(prize.name).to_lower())
	if prize.has("calls"):
		get_tree().call_group(&"lobby_phone", &"ring")
	if is_instance_valid(_by) and _by.global_position.distance_to(global_position) < 4.0:
		Hands.of(_by).take(_mug() if prize.has("mug") else _slip(prize))


func _slip(prize: Dictionary) -> Held:
	var slip := Held.new(&"contest_slip", "Prize slip", Vector3(0.13, 0.004, 0.085))
	box(Vector3(0.13, 0.001, 0.085), Vector3(0, 0.001, 0), "#f0dfa8 r0.8", slip)
	box(Vector3(0.13, 0.0012, 0.012), Vector3(0, 0.0012, -0.0365), "#b8532a r0.7", slip)
	var label := words(prize.slip, 0.0085, Vector3(0, 0.0025, 0.008), Color("3a2418"), "typed", slip)
	label.rotation.x = -PI / 2.0
	slip.pose = Transform3D(Basis(Vector3.RIGHT, 1.15), Vector3(0.1, -0.09, -0.27))
	return slip


func _mug() -> Held:
	var mug := Held.new(&"mug", "Halflight mug", Vector3(0.09, 0.095, 0.09))
	lathe([Vector2(0, 0), Vector2(0.038, 0), Vector2(0.041, 0.006), Vector2(0.041, 0.092), Vector2(0.038, 0.095), Vector2(0.036, 0.09), Vector2(0.036, 0.01), Vector2(0, 0.008)], Vector3.ZERO, "#b8532a r0.25", mug)
	tube([Vector3(0.04, 0.076, 0), Vector3(0.064, 0.072, 0), Vector3(0.07, 0.048, 0), Vector3(0.062, 0.026, 0), Vector3(0.04, 0.022, 0)], 0.005, "#b8532a r0.25", mug)
	var label := words("108.3", 0.026, Vector3(0, 0.05, 0.0425), Color("f4e8cc"), "round", mug)
	label.no_depth_test = false
	mug.pose = Transform3D(Basis(Vector3.UP, -0.35), Vector3(0.2, -0.26, -0.45))
	return mug
