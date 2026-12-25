class_name SuburbSwings
extends Prop
## A frame with two swings, to sit on or push.

const HOOK := 2.02
const SEAT := 0.44

var _hung: Array[Node3D] = []
var _seats: Array[Seat] = []
var _angles: Array[float] = [0.0, 0.0]
var _speeds: Array[float] = [0.0, 0.0]


func _ready() -> void:
	part(SuburbKit.mesh("street/yard", "swings"), Vector3.ZERO)
	for i: int in 2:
		var x := -0.62 + 1.24 * i
		var hung := pivot(Vector3(x, HOOK, 0))
		part(SuburbKit.mesh("street/yard", "swing"), Vector3.ZERO, hung)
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
	for i: int in 2:
		var driven := i == sitter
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
