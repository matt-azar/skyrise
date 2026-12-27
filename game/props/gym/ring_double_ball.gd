extends GymRingProp
## A ball held between floor and ceiling by two cords. It dodges, comes back, and
## has to be met in the middle.

const MIDDLE := 1.5
const TOP := 3.7
const RADIUS := 0.105
const HINT := "[A] [D] or the mouse  Hit it as it comes through the middle      [Esc]  Step away"
const EYE := Vector3(0, 1.64, 0.88)

var away := Vector2.ZERO
var speed := Vector2.ZERO
var streak := 0
var best := 0

var _ball: Node3D
var _cords: Array[MeshInstance3D] = []
var _station: PropStation
var _fists: GymRingFists


func _ready() -> void:
	remember()
	_ball = pivot(Vector3(0, MIDDLE, 0))
	ball(RADIUS, Vector3.ZERO, "#1c2b4a r0.36", _ball)
	lathe([Vector2(0.1055, 0), Vector2(0.1062, 0.012), Vector2(0.1055, 0.024)], Vector3(0, -0.012, 0), "#e4572e r0.4", _ball)
	for y: float in [-1.0, 1.0]:
		cylinder(0.018, 0.03, Vector3(0, y * RADIUS, 0), "chrome", _ball)
		_cords.append(cylinder(0.007, 1.0, Vector3.ZERO, "#f1ece0 r0.8"))
	_station = station("Hit the double-end ball", HINT,
			Vector3(0.36, 0.5, 0.36), Vector3(0, MIDDLE, 0), EYE, Vector3(0, MIDDLE, 0))
	_station.began.connect(func() -> void:
		_fists = GymRingFists.new()
		_station.view.add_child(_fists)
		_fists.target = _station.view.to_local(to_global(Vector3(0, MIDDLE, RADIUS + 0.06)))
		_fists.landed.connect(_landed)
		streak = 0
		_station.say_hint(("Best: %d in a row      " % best if best > 0 else "") + HINT))
	_station.finished.connect(func() -> void:
		_fists.queue_free()
		_fists = null)
	_station.pressed.connect(func(event: InputEvent) -> void: _fists.take(event))
	wake_within(3.0)
	_stretch()


func capture() -> Variant:
	return best


func restore(state: Variant) -> void:
	best = int(state)


func is_busy() -> bool:
	return _station.in_use() or away.length() > 0.004 or speed.length() > 0.03


func _process(delta: float) -> void:
	var left := minf(delta, 0.05)
	while left > 0.0: # In small steps, because the cords are stiff.
		var step := minf(left, 0.008)
		speed += (-away * 120.0 - speed * 1.5) * step
		away += speed * step
		left -= step
	away = away.limit_length(0.55)
	_stretch()


func _landed(hand: int, power: float) -> void:
	if absf(away.x) > 0.13 or away.y < -0.18:
		if streak > 2:
			tell("%d in a row. Then you missed." % streak, 1.8)
		streak = 0
		return
	streak += 1
	if streak > best:
		best = streak
	if streak % 5 == 0:
		tell("%d in a row." % streak, 1.5)
	speed += Vector2((-0.5 if hand == 1 else 0.5) * randf_range(0.6, 1.8), -2.2 - power * 3.0)
	sound(S + "slap", Vector3(0, MIDDLE, 0), -5.0, randf_range(1.05, 1.25))


func _stretch() -> void:
	_ball.position = Vector3(away.x, MIDDLE - away.length_squared() * 0.4, away.y)
	_ball.rotation = Vector3(away.y, 0, -away.x) * 0.9
	for i: int in 2:
		var from := _ball.position + _ball.basis * Vector3(0, -RADIUS if i == 0 else RADIUS, 0)
		var to := Vector3(0, 0.03 if i == 0 else TOP, 0)
		var way := to - from
		var turn := Quaternion(Vector3.UP, way.normalized())
		_cords[i].transform = Transform3D(Basis(turn) * Basis.from_scale(Vector3(1, way.length(), 1)), (from + to) / 2.0)
