extends Prop
## A tall clock that has stopped. The key is somewhere in the shop. Eight turns
## last it eight days, and it counts them even while nobody is here.

const Stock := preload("res://game/props/mall/east16/stock.gd")
const FULL := 8
const EIGHT_DAYS := 691200.0
const FACE := Vector3(0, 1.88, 0.165)

var turns := 0
var wound_at := 0.0

var _pendulum: Node3D
var _hours: Node3D
var _minutes: Node3D
var _weights: Array[Node3D] = []
var _clock := 0.0
var _side := 1.0


func _ready() -> void:
	remember()
	var face := Stock.new("clocks")
	face.put("face_roman", Vector3(0.33, 0.33, 0.012), FACE - Vector3(0, 0, 0.006), Basis.IDENTITY, Color("#b8862f"))
	face.done(self, true)
	_hours = _hand(0.085, 0.013)
	_minutes = _hand(0.13, 0.008)
	_minutes.position.z += 0.004
	_pendulum = pivot(Vector3(0, 1.5, 0.1))
	box(Vector3(0.012, 0.62, 0.006), Vector3(0, -0.31, 0), "#6b4a2c r0.6", _pendulum)
	var bob := cylinder(0.065, 0.016, Vector3(0, -0.64, 0), "brass", _pendulum)
	bob.rotation.x = PI / 2
	for side: float in [-1.0, 1.0]:
		var weight := pivot(Vector3(side * 0.1, 0.62, 0.05))
		cylinder(0.026, 0.16, Vector3.ZERO, "brass", weight)
		box(Vector3(0.003, 1.0, 0.003), Vector3(0, 0.55, 0), "brass", weight)
		_weights.append(weight)
	handle("Wind the clock", Vector3(0.4, 0.44, 0.12), FACE + Vector3(0, 0, 0.03), _wind)
	_tell()


func capture() -> Dictionary:
	return {"turns": turns, "at": wound_at}


func restore(state: Dictionary) -> void:
	turns = int(state.get("turns", 0))
	wound_at = float(state.get("at", 0.0))
	_tell()


func running() -> bool:
	return turns >= FULL and Time.get_unix_time_from_system() - wound_at < EIGHT_DAYS


func _wind(_player: Player) -> void:
	if running():
		Captions.say(self, "Fully wound. It has %d days in it." % ceili((EIGHT_DAYS - Time.get_unix_time_from_system() + wound_at) / 86400.0))
		return
	if not Hands.has(self, "clock_key"):
		Captions.say(self, "It stopped at ten to five. There is a keyhole in its face, and no key.")
		return
	if turns >= FULL: # It has run down since.
		turns = 0
	turns += 1
	sound("mall_winding", FACE, -4.0, 0.9 + turns * 0.03)
	if turns == FULL:
		wound_at = Time.get_unix_time_from_system()
		_clock = 0.0
		sound("mall_strike_0", FACE, -6.0)
		Captions.say(self, "It draws a breath and goes on from where everyone else is.")
		Facts.announce(&"device_used", "tall clock")
	_tell()


func _process(delta: float) -> void:
	if not Stock.near(self, 12.0) or not running():
		return
	_clock += delta
	_pendulum.rotation.z = sin(_clock * PI) * 0.09
	var side := signf(sin(_clock * PI))
	if side != _side:
		_side = side
		sound("mall_tock", FACE, -15.0, 0.6 if side > 0 else 0.66)
		_tell()


func _tell() -> void:
	var time := 17400.0
	if running():
		var now := Time.get_time_dict_from_system()
		time = float(int(now.hour) % 12 * 3600 + int(now.minute) * 60 + int(now.second))
	_hours.rotation.z = -TAU * time / 43200.0
	_minutes.rotation.z = -TAU * fmod(time, 3600.0) / 3600.0
	for weight: Node3D in _weights:
		var height := 0.62 + 0.5 * float(turns) / FULL
		create_tween().tween_property(weight, "position:y", height, 0.4)


func _hand(length: float, wide: float) -> Node3D:
	var node := pivot(FACE + Vector3(0, 0, 0.004))
	box(Vector3(wide, length, 0.003), Vector3(0, length / 2 - 0.012, 0), "#1a1613 r0.4", node)
	return node
