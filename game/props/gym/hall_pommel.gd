extends GymHallRig
## The pommel horse. The body swings from side to side, and A or D has to be
## pressed as it reaches that side. In time, it swings round; out of time, off.

const TOP := 1.15
const HINT := "Swing in time:  [A]  far left     [D]  far right     [Q]  Get off"

var circles := 0
var misses := 0

var _beat := 0.0 # In half swings. Odd numbers are to the right.
var _pace := 1.15
var _hit := false
var _size := 0.0
var _off := -1.0


func _ready() -> void:
	open_desk("Get on the horse", HINT, Vector3(1.5, 0.7, 0.45),
			Vector3(0, TOP - 0.2, 0.05), Vector3(0, 1.95, 0.35), Vector3(0, 1.1, -1.4))


func _mount() -> void:
	circles = 0
	misses = 0
	_beat = 0.0
	_pace = 1.15
	_size = 0.25
	_hit = true
	_off = -1.0
	sound("gym_hall_grab", Vector3(0, TOP + 0.1, 0), -8.0)


## Where the swing is: -1 far left, 1 far right.
func side() -> float:
	return sin(_beat * PI)


func _key(event: InputEvent) -> void:
	if _off >= 0.0:
		return
	if event.is_action_pressed(&"extra"):
		_get_off()
	elif event.is_action_pressed(&"left"):
		_swing(-1.0)
	elif event.is_action_pressed(&"right"):
		_swing(1.0)


func _swing(to: float) -> void:
	if side() * to > 0.55 and not _hit:
		_hit = true
		misses = 0
		circles += 1
		_size = minf(_size + 0.14, 1.0)
		_pace = minf(_pace + 0.025, 1.75)
		sound("gym_hall_grab", Vector3(to * 0.2, TOP + 0.1, 0), -10.0, 1.0 + 0.1 * to)
		if circles % 2 == 0:
			desk.say_hint("Times round: %d     %s" % [circles / 2, HINT])
	else:
		_miss()


func _miss() -> void:
	misses += 1
	_size = maxf(_size - 0.3, 0.12)
	sound("gym_hall_brush", Vector3(0, TOP, 0), -10.0)
	if misses >= 3:
		_get_off()


func _get_off() -> void:
	_off = 0.0
	if circles >= 4:
		judged(5.0 + minf(circles, 30) * 0.15)
		fact("gym_pommel")


func _ride(delta: float) -> void:
	if _off >= 0.0:
		_off += delta
		var drop := minf(_off / 0.4, 1.0)
		see(Vector3(0, lerpf(1.95, EYES, drop * drop), lerpf(0.35, 1.0, drop)), Basis.IDENTITY)
		if _off >= 0.4:
			sound("gym_hall_mat", Vector3(0, 0, 1), -6.0)
			desk.leave()
		return
	var before := side()
	_beat += delta * _pace
	var now := side()
	if signf(before) != signf(now):
		if not _hit and circles > 0:
			_miss()
			if _off >= 0.0:
				return
		_hit = false
		sound("gym_hall_whoosh", Vector3(now, 1.2, 0), -24.0 + 10.0 * _size, 0.9)
	var sway := now * _size
	var eye := Vector3(-0.3 * sway, 1.98 + 0.05 * absf(sway), 0.32 - 0.12 * _size * cos(_beat * TAU))
	see(eye, Basis.from_euler(Vector3(-0.42, 0.3 * sway, 0.24 * sway)))
