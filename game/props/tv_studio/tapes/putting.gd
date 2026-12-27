extends Prop
## A strip of green carpet, a putter and one ball. The floor leans a little.

const TEE := Vector2(-1.55, 0)
const CUP := Vector2(1.55, 0)
const TOP := 0.035
const DRAG := 0.85
const BAR := 0.6 # Length of the power bar.

var holed := 0
var best := 0

var _streak := 0
var _ball: MeshInstance3D
var _putter: Node3D
var _arrow: Node3D
var _bar: Node3D
var _track: Node3D # What the bar fills.
var _last: MeshInstance3D # How hard the last swing was.
var _last_power := 0.0
var _missed := "" # Why the ball is not in the cup.
var _station: PropStation
var _count: Label3D
var _angle := 0.0
var _power := 0.0
var _charging := false
var _at := TEE
var _speed := Vector2.ZERO
var _rolling := false
var _rest := 0.0


func _ready() -> void:
	remember()
	_ball = ball(0.022, Vector3.ZERO, "#f3f0e6 r0.3")
	_putter = pivot(Vector3.ZERO)
	cylinder(0.006, 0.85, Vector3(0, 0.47, 0), "chrome", _putter)
	cylinder(0.012, 0.22, Vector3(0, 0.84, 0), "#c9652a r0.7", _putter)
	box(Vector3(0.022, 0.03, 0.11), Vector3(0, 0.05, 0), "chrome", _putter)
	_arrow = pivot(Vector3(TEE.x, TOP + 0.004, 0))
	for i: int in 6:
		box(Vector3(0.05, 0.002, 0.008), Vector3(0.12 + i * 0.1, 0, 0), "#e2d8c2 r0.7", _arrow)
	_bar = pivot(Vector3(TEE.x - 0.12, TOP + 0.01, 0.32))
	box(Vector3(1, 0.006, 0.03), Vector3(0.5, 0, 0), "#ffae3c g2", _bar)
	_track = pivot(_bar.position)
	box(Vector3(BAR + 0.012, 0.004, 0.042), Vector3(BAR / 2.0, -0.002, 0), "#2a2622 r0.8", _track)
	_last = box(Vector3(0.008, 0.008, 0.05), Vector3.ZERO, "#f3ead3 g0.6", _track)
	_count = words("", 0.085, Vector3(2.02, 0.2, 0.0), Color("#f3ead3"), "typed")
	_count.rotation.y = -PI / 2.0
	_station = station("Putt", "[A] [D]  Aim      Hold [Space]  Swing      [Esc]  Step away", Vector3(0.6, 0.5, 0.6), Vector3(TEE.x, 0.3, 0.05), Vector3(TEE.x - 0.75, 1.25, 0.16), Vector3(0.1, 0.0, 0.0))
	_station.began.connect(_show)
	_station.finished.connect(func() -> void:
		_charging = false
		_power = 0.0
		_show())
	_reset()


func capture() -> Variant:
	return {"holed": holed, "best": best}


func restore(state: Variant) -> void:
	holed = int((state as Dictionary).get("holed", 0))
	best = int((state as Dictionary).get("best", 0))
	_show()


func _reset() -> void:
	_at = TEE
	_speed = Vector2.ZERO
	_rolling = false
	_power = 0.0
	_ball.show()
	_show()


func _show() -> void:
	_ball.position = Vector3(_at.x, TOP + 0.022, _at.y)
	var using := _station.in_use()
	_arrow.visible = using and not _rolling
	_bar.visible = using and _charging
	_track.visible = using and not _rolling
	_last.visible = _last_power > 0.0
	_last.position.x = _last_power * BAR
	_arrow.rotation.y = -_angle
	var swing := -0.28 * _power if _charging else 0.0
	_putter.position = Vector3(TEE.x - 0.06 + swing, 0, 0) if using else Vector3(TEE.x - 0.5, 0, -0.3)
	_putter.rotation.z = -swing * 0.9
	_count.text = "SUNK %d   BEST RUN %d" % [holed, best]


## Hits the ball: angle in radians from the line to the cup, power 0 to 1.
func hit(angle: float, power: float) -> void:
	_speed = Vector2.RIGHT.rotated(angle) * lerpf(0.5, 3.2, power)
	_rolling = true
	_missed = "The ball stopped short."
	_rest = 0.0
	sound("tv_putt", Vector3(TEE.x, 0.1, 0), -6.0)


func _process(delta: float) -> void:
	if _rolling:
		_roll(minf(delta, 0.05))
	elif _station.in_use():
		_angle = clampf(_angle + _station.stick().x * delta * 0.12, -0.25, 0.25)
		if _station.is_held():
			_charging = true
			_power = minf(_power + delta * 0.6, 1.0)
		elif _charging:
			_charging = false
			_last_power = _power
			hit(_angle, _power)
			_power = 0.0
		_bar.scale.x = maxf(_power * BAR, 0.01)
		_show()


func _roll(delta: float) -> void:
	var speed := _speed.length()
	if speed > 0.02:
		_speed -= _speed / speed * minf(DRAG * delta, speed)
		_speed.y += 0.05 * sin(_at.x * 1.9 + 0.6) * delta * 2.0 # The lean.
		_at += _speed * delta
		_ball.rotate_z(-_speed.x * delta / 0.022)
		if absf(_at.y) > 0.36: # The raised edge.
			_at.y = 0.36 * signf(_at.y)
			_speed.y *= -0.5
		if _at.x > 1.86:
			_at.x = 1.86
			_speed.x *= -0.35
			sound("tv_putt", Vector3(1.86, 0.1, 0), -14.0, 0.7)
		if _at.distance_to(CUP) < 0.056 and speed >= 1.5:
			_missed = "The ball was too fast to drop."
		elif _at.x > CUP.x + 0.06 and _missed.ends_with("short."):
			_missed = "The ball rolled past the cup."
		if _at.distance_to(CUP) < 0.056 and speed < 1.5:
			holed += 1
			_streak += 1
			best = maxi(best, _streak)
			_speed = Vector2.ZERO
			_ball.hide()
			sound("tv_cup", Vector3(CUP.x, 0.05, 0), -4.0)
			Captions.say(self, "In." if _streak == 1 else "In. %d in a row." % _streak)
			_rest = 0.0
	else:
		_rest += delta
		if _rest > 1.2:
			if _ball.visible:
				_streak = 0
				Captions.say(self, _missed, 2.0)
			_reset()
			return
	_ball.position = Vector3(_at.x, TOP + 0.022, _at.y)
	_count.text = "SUNK %d   BEST RUN %d" % [holed, best]
