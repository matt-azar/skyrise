class_name VaultBlower
extends Prop
## The hand-cranked blower. Turning it moves the air and brings up the lamps on the
## shelter's own circuit, which then fade over a few minutes.

const FULL_TURNS := 14.0
const FADE_SECONDS := 240.0

var charge := 0.0

var _station: PropStation
var _crank: Node3D
var _fan: Node3D
var _needle: Node3D
var _ribbons: Array[Node3D] = []
var _whir: AudioStreamPlayer3D
var _speed := 0.0
var _told := -1.0
var _best := false


func _ready() -> void:
	remember()
	add_to_group(&"vault_dynamos")
	_crank = pivot(Vector3(0.0, 1.08, 0.42))
	cylinder(0.05, 0.1, Vector3(0, 0, 0), "steel", _crank).rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]:
		var arm := box(Vector3(0.045, 0.32, 0.03), Vector3(0, side * 0.16, 0.03), "steel", _crank)
		arm.position.y = side * 0.15
		cylinder(0.02, 0.17, Vector3(0, side * 0.3, 0.13), "#c23a2c r0.45", _crank).rotation.x = PI / 2.0
	BarMesh.merge(_crank)
	_fan = pivot(Vector3(0, 1.08, 0.24))
	for i: int in 8:
		var blade := box(Vector3(0.06, 0.24, 0.01), Vector3(sin(TAU * i / 8.0), cos(TAU * i / 8.0), 0) * 0.18, "#8b938a r0.4 m0.6", _fan)
		blade.basis = Basis(Vector3.BACK, -TAU * i / 8.0) * Basis(Vector3.UP, 0.6)
	BarMesh.merge(_fan)
	var gauge := pivot(Vector3(0.62, 1.62, 0.3))
	cylinder(0.1, 0.04, Vector3.ZERO, "#16171a r0.4", gauge).rotation.x = PI / 2.0
	cylinder(0.088, 0.004, Vector3(0, 0, 0.021), "#f2ead0 r0.4 g0.25", gauge).rotation.x = PI / 2.0
	for i: int in 9:
		var angle := lerpf(2.2, -2.2, i / 8.0)
		var mark := box(Vector3(0.004, 0.016, 0.001), Vector3(-sin(angle) * 0.072, cos(angle) * 0.072, 0.024), "#1c1a18 r0.5" if i > 2 else "#a02c28 r0.5", gauge)
		mark.rotation.z = angle
	words("AIR", 0.026, Vector3(0, -0.035, 0.024), Color("1c1a18"), "sign", gauge)
	_needle = pivot(Vector3(0, 0, 0.026), gauge)
	box(Vector3(0.005, 0.066, 0.001), Vector3(0, 0.028, 0), "#a02c28 r0.4", _needle)
	for i: int in 3:
		var ribbon := pivot(Vector3(-0.55 + i * 0.12, 2.14, 0.32))
		box(Vector3(0.03, 0.26, 0.001), Vector3(0, -0.13, 0), "#e2b834 r0.7", ribbon)
		_ribbons.append(ribbon)
	_station = station("Turn the crank", "[Space]  Hold to turn      [Esc]  Let go", Vector3(0.6, 0.9, 0.35), Vector3(0, 1.08, 0.5), Vector3(-0.35, 1.72, 1.9), Vector3(0.12, 1.3, 0.2))
	_whir = loop("loop_vault_blower", Vector3(0, 1.1, 0.2), -40.0, 34.0)
	Blocks.light_from_probes(self)
	_show()


func capture() -> Variant:
	return charge


func restore(state: Variant) -> void:
	charge = float(state)
	_told = -1.0


func current() -> float:
	return smoothstep(0.0, 1.0, charge)


## Turns the crank by hand for a time, as holding the key does.
func turn(seconds: float) -> void:
	_speed = move_toward(_speed, 1.15, seconds * 0.8)


func _physics_process(delta: float) -> void:
	if _station.is_held():
		turn(delta)
	else:
		_speed = move_toward(_speed, 0.0, delta * 0.35)
	if _speed > 0.0:
		_crank.rotation.z -= TAU * _speed * delta
		_fan.rotation.z -= TAU * _speed * 4.0 * delta
		charge = minf(charge + _speed * delta / FULL_TURNS, 1.0)
		if charge >= 1.0 and not _best:
			_best = true
			Captions.say(self, "White, all the way down the corridor. Somebody can sleep.")
	elif charge > 0.0:
		charge = maxf(charge - delta / FADE_SECONDS, 0.0)
	else:
		_best = false
	var loud := maxf(_speed, 0.0)
	if loud > 0.02 and not _whir.playing:
		_whir.play()
	elif loud <= 0.02:
		_whir.stop()
	_whir.volume_db = linear_to_db(maxf(loud * 0.8, 0.001))
	_whir.pitch_scale = lerpf(0.5, 1.1, clampf(loud, 0.0, 1.0))
	if absf(charge - _told) > 0.008 or (charge == 0.0 and _told != 0.0):
		_told = charge
		VaultDynamo.tell(self)
	if VaultKit.near(self, 16.0):
		_show()


func _show() -> void:
	_needle.rotation.z = lerpf(2.2, -2.2, charge)
	var time := Time.get_ticks_msec() / 1000.0
	for i: int in _ribbons.size():
		_ribbons[i].rotation.x = -clampf(_speed, 0.0, 1.0) * (1.25 + 0.18 * sin(time * 17.0 + i * 2.0)) - 0.02
