class_name GymPoolDive
extends Node
## Takes the camera of a diver through the air and into the water, then lets the
## player swim on from there. The starting blocks, the springboard and the
## platform share it.

const PULL := 9.8
const LEAN := 0.32 # Seconds before a diver starts to tip.
const TUCK := 6.9 # Radians a second.
const TWIST := 7.5
const GLIDE := 0.85
const FLOP := "Belly flop"

var pool: GymPool

var _station: PropStation
var _at: Vector3 # In the basin's space.
var _speed: Vector3
var _yaw := 0.0
var _pitch := 0.0 # Forward is negative, as when looking down.
var _base := 0.0
var _twist := 0.0
var _time := 0.0
var _long := 1.0
var _style := ""
var _gliding := -1.0
var _tucked := 0.0
var _height := 0.0


## Said on the board, because a dive is too short to read anything in.
static func explain(from: Node) -> void:
	Captions.say(from, "During a dive, hold [Space] to spin and [A] or [D] to twist.", 5.0)


## Leaves from `at` in the basin's space with a speed. Styles: racing, forward, back, bomb.
func begin(station: PropStation, at: Vector3, speed: Vector3, yaw: float, style: String) -> void:
	_station = station
	_at = at
	_speed = speed
	_yaw = yaw
	_style = style
	_time = 0.0
	_tucked = 0.0
	_twist = 0.0
	_gliding = -1.0
	_pitch = -0.05
	_height = at.y + maxf(speed.y, 0.0) ** 2 / (2.0 * PULL) - GymPool.WATER_Y
	_long = (speed.y + sqrt(speed.y * speed.y + 2.0 * PULL * maxf(at.y - GymPool.WATER_Y, 0.1))) / PULL
	# Left alone, a dive goes in head first and a racing dive nearly flat.
	var whole: float = {"racing": -0.62, "forward": -PI / 2.0, "back": PI / 2.0, "bomb": -0.35}[style]
	_base = whole / maxf(_long - LEAN * 0.5, 0.2)
	station.say_hint("[Space]  Tuck and spin     [A] [D]  Twist" if style in ["forward", "back"] else "")
	set_process(true)


func is_busy() -> bool:
	return is_processing()


func _ready() -> void:
	set_process(false)


func _process(delta: float) -> void:
	if not _station.in_use(): # They stepped away in mid-air. The station put them back.
		set_process(false)
		return
	delta = minf(delta, 0.05)
	_time += delta
	if _gliding >= 0.0:
		_glide(delta)
		return
	_speed.y -= PULL * delta
	_at += _speed * delta
	if _style in ["forward", "back"] and _station.is_held():
		_pitch += signf(_base) * TUCK * delta
		_tucked += delta
	else:
		_pitch += _base * delta * smoothstep(0.0, LEAN, _time)
	if _style in ["forward", "back"]:
		_twist += _station.stick().x * TWIST * delta
	_station.aim(pool.global_transform * Transform3D(_turn(), _at))
	if _at.y <= GymPool.WATER_Y + 0.05:
		_enter()


func _turn() -> Basis:
	return Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pitch) * Basis(Vector3.UP, _twist)


func _enter() -> void:
	var bomb := _style == "bomb"
	var turned := absf(_pitch)
	# How far from straight: head first is a quarter turn, feet first a whole one.
	var past := fposmod(turned, TAU)
	var off := minf(absf(past - PI / 2.0), minf(past, TAU - past) + 0.12)
	var clean := clampf(1.0 - off / 1.1, 0.0, 1.0)
	pool.splash(Vector3(_at.x, 0, _at.z), 1.6 if bomb else lerpf(1.25, 0.5, clean) if _style != "racing" else 0.8)
	if _style != "racing":
		var turns := floori((turned + 0.9) / TAU)
		var twists := roundi(absf(_twist) / PI)
		var score := 0.0
		var title := ""
		if bomb:
			score = clampf(4.0 + _height * 1.4, 4.0, 10.0)
			title = "Cannonball"
		else:
			score = clampf(3.0 + clean * 4.0 + minf(turns, 3) * 1.0 + minf(twists, 2) * 0.4 + minf(_height, 6.0) * 0.12, 1.0, 10.0)
			if off > 0.9:
				score = minf(score, 3.5)
			title = FLOP if off > 0.9 else ("Forward" if _style == "forward" else "Back") + " dive"
			if off <= 0.9 and turns > 0:
				title += ", " + ("one somersault" if turns == 1 else "%d somersaults" % turns)
			if off <= 0.9 and twists > 0:
				title += ", " + ("half twist" if twists == 1 else "full twist" if twists == 2 else "%d half twists" % twists)
		pool.judge(score, title)
	_gliding = 0.0
	_twist = 0.0
	var heading := Vector3.BACK.rotated(Vector3.UP, 0.0)
	if _style == "racing":
		_speed = heading * 4.4 + Vector3.DOWN * 2.0
		_pitch = -0.4
	else:
		_speed = heading * maxf(_speed.z * 0.7, 0.8) + Vector3.DOWN * (1.6 if bomb else 3.4)
		_pitch = clampf(wrapf(_pitch, -PI, PI), -1.35, 0.3) if _style != "back" else -1.2
	_yaw = PI


## Under water: the speed runs out while the body levels off.
func _glide(delta: float) -> void:
	_gliding += delta
	_speed *= exp(-1.5 * delta)
	_speed.y = lerpf(_speed.y, 0.0, 1.0 - exp(-2.2 * delta))
	_at += _speed * delta
	_at.y = maxf(_at.y, 2.05)
	_pitch = lerpf(_pitch, -0.05, 1.0 - exp(-2.6 * delta))
	_station.aim(pool.global_transform * Transform3D(_turn(), _at))
	if _gliding < GLIDE:
		return
	set_process(false)
	var player := _station.player
	var feet := _at - Vector3.UP * (Player.STAND_HEIGHT - Player.EYE_BELOW_TOP)
	player.place(pool.to_global(feet), _yaw, _pitch)
	_station.leave()
	player.velocity = _speed
