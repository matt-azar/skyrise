class_name SuburbSwings
extends Prop
## A frame with two swings. Sit on one, and after a while the other keeps time.

const HOOK := 2.02
const SEAT := 0.44

var _hung: Array[Node3D] = []
var _seats: Array[Seat] = []
var _angles: Array[float] = [0.0, 0.0]
var _speeds: Array[float] = [0.0, 0.0]
var _sat := 0.0


func _ready() -> void:
	const RED := "#b5483c r0.4 m0.1"
	for side: float in [-1.0, 1.0]:
		for lean: float in [-1.0, 1.0]:
			tube([Vector3(side * 1.55, 0, lean * 0.85), Vector3(side * 1.4, HOOK + 0.05, 0)], 0.024, RED)
		tube([Vector3(side * 1.51, 0.55, -0.62), Vector3(side * 1.51, 0.55, 0.62)], 0.016, RED)
	tube([Vector3(-1.44, HOOK + 0.05, 0), Vector3(1.44, HOOK + 0.05, 0)], 0.028, RED)
	for i: int in 2:
		var x := -0.62 + 1.24 * i
		var hung := pivot(Vector3(x, HOOK, 0))
		for side: float in [-1.0, 1.0]:
			tube([Vector3(side * 0.2, 0, 0), Vector3(side * 0.2, SEAT - HOOK, 0)], 0.006, "#8e9296 r0.4 m0.8", hung)
		rounded(Vector3(0.46, 0.025, 0.17), 0.01, Vector3(0, SEAT - HOOK, 0), "#2e3a52 r0.6", hung)
		_hung.append(hung)
		var seat := Seat.new()
		seat.name = "Seat%d" % (i + 1)
		seat.prompt = "Sit on the swing"
		seat.size = Vector3(0.55, 1.1, 0.4)
		seat.position = Vector3(x, SEAT + 0.02, 0)
		add_child(seat)
		seat.used.connect(func(_player: Player) -> void:
			_speeds[i] += 0.3
			set_process(true))
		_seats.append(seat)
		var push := handle("Push the swing", Vector3(0.5, 0.3, 0.14), Vector3(0, SEAT - HOOK - 0.02, 0), func(_player: Player) -> void:
			_speeds[i] += 0.8
			set_process(true), hung)
		push.name = "Push%d" % (i + 1)
	set_process(false)


func swing_of(i: int) -> float:
	return _angles[i]


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	var pace := sqrt(9.8 / (HOOK - SEAT))
	var moving := false
	var sitter := -1
	for i: int in 2:
		if _seats[i].sitter != null:
			sitter = i
	_sat = _sat + delta if sitter >= 0 else 0.0
	if _sat > 9.0 and absf(_speeds[1 - sitter]) < 0.05 and absf(_angles[1 - sitter]) < 0.03:
		if not SuburbTown.of(self).is_watched(to_global(Vector3(-0.62 + 1.24 * (1 - sitter), SEAT, 0))):
			_angles[1 - sitter] = -_angles[sitter] # Out of step, exactly.
			_speeds[1 - sitter] = -_speeds[sitter]
	for i: int in 2:
		var driven := i == sitter or (sitter >= 0 and _sat > 9.0 and absf(_angles[i]) + absf(_speeds[i]) > 0.02)
		var before := _speeds[i]
		_speeds[i] -= pace * pace * sin(_angles[i]) * delta
		var reach := Vector2(_angles[i], _speeds[i] / pace).length()
		if driven and reach < deg_to_rad(24.0):
			_speeds[i] += signf(_speeds[i]) * 0.09 * delta * pace
		else:
			_speeds[i] *= exp(-0.16 * delta)
		_angles[i] += _speeds[i] * delta
		if signf(before) != signf(_speeds[i]) and reach > 0.09:
			sound("suburb_swing", _hung[i].position, -26.0 + 14.0 * minf(reach / 0.42, 1.0), 0.94 + 0.12 * i)
		if not driven and reach < 0.004:
			_angles[i] = 0.0
			_speeds[i] = 0.0
		else:
			moving = true
		_hung[i].rotation.x = _angles[i]
		_seats[i].position = Vector3(_hung[i].position.x, HOOK, 0) + Basis(Vector3.RIGHT, _angles[i]) * Vector3(0, SEAT + 0.02 - HOOK, 0)
	if not moving and sitter < 0:
		set_process(false)
