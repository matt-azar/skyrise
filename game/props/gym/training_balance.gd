extends Prop
## A plank on a roller. A and D shift the weight, and the longest stand is kept.

const EYE := Vector3(0, 1.78, 0)
const MOST := 0.24

var best := 0.0

var _station: PropStation
var _board: Node3D
var _roller: Node3D
var _tilt := 0.0
var _speed := 0.0
var _time := 0.0
var _up := false
var _drift := 0.0


func _ready() -> void:
	remember()
	_roller = pivot(Vector3(0, 0.075, 0))
	var drum := BowlingAssembly.new()
	drum.cylinder(0.075, 0.34, Vector3.ZERO, "#e4572e r0.6", Vector3(90, 0, 0), 28)
	drum.cylinder(0.055, 0.342, Vector3.ZERO, "#f1ece0 r0.6", Vector3(90, 0, 0), 28)
	part(drum.build(), Vector3.ZERO, _roller)
	_board = pivot(Vector3(0, 0.15, 0))
	var plank := BowlingAssembly.new()
	plank.rounded(Vector3(0.82, 0.022, 0.27), 0.01, Vector3(0, 0.011, 0), "maple")
	for side: float in [-1.0, 1.0]:
		plank.rounded(Vector3(0.2, 0.006, 0.23), 0.002, Vector3(side * 0.24, 0.024, 0), "#1d1f24 r0.95")
		plank.box(Vector3(0.03, 0.02, 0.27), Vector3(side * 0.39, -0.008, 0), "#f2b632 r0.5")
	part(plank.build(), Vector3.ZERO, _board)
	_board.rotation.z = MOST
	_station = station("Step on the balance board", "[A] [D]  Shift your weight      [Esc]  Step off", Vector3(0.9, 0.7, 0.5), Vector3(0, 0.3, 0), EYE, EYE + Vector3(0, -0.12, -1))
	_station.began.connect(func() -> void:
		_tilt = 0.1
		_speed = 0.0
		_time = 0.0
		_up = true
		set_process(true)
		fact("gym_balance"))
	_station.finished.connect(func() -> void:
		set_process(false)
		if is_inside_tree():
			_fall()
			_board.rotation.z = MOST)
	set_process(false)


func capture() -> Variant:
	return best


func restore(state: Variant) -> void:
	best = float(state)


func _process(delta: float) -> void:
	var lean := _station.stick().x
	if _up:
		_time += delta
		_drift = lerpf(_drift, randf_range(-1.0, 1.0), delta * 5.0)
		# It falls faster the further it leans, and faster the longer one stands.
		_speed += (_tilt * (4.0 + _time * 0.06) + _drift * 1.6 - lean * 2.3) * delta
		_speed *= 1.0 - 0.9 * delta
		_tilt += _speed * delta
		if absf(_tilt) >= MOST:
			_tilt = MOST * signf(_tilt)
			_fall()
	elif lean != 0.0 and signf(lean) == signf(_tilt): # Lean the other way to rise again.
		_up = true
		_time = 0.0
		_speed = -signf(_tilt) * 0.35
	_board.rotation.z = -_tilt
	_board.position.x = _tilt * 0.12
	_roller.position.x = _tilt * 0.5
	_roller.rotation.z = -_tilt * 6.0
	_station.aim(global_transform * Transform3D(Basis.from_euler(Vector3(-0.1, 0, -_tilt * 0.35)), EYE + Vector3(_tilt * 0.4, -absf(_tilt) * 0.1, 0)))


func _fall() -> void:
	if not _up:
		return
	_up = false
	_speed = 0.0
	sound("gym_training_flip", Vector3.ZERO, -4.0, 0.8)
	if _time > 3.0:
		var line := "%.1f seconds." % _time
		if _time > best:
			best = _time
			line += " Your best." if _time < 60.0 else " You could do this for a living, if anyone did."
		Captions.say(self, line)
