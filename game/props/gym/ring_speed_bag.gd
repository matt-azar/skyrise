class_name GymRingSpeedBag
extends GymRingProp
## A speed bag under its drum. Each punch sends it against the board three times,
## and the next has to meet it as it comes back. Good time makes it faster.
##
## The origin is on the floor at the wall, and the boxer stands at +Z.

const RECORD := "speed_bag"
const SECONDS := 30.0
const SWIVEL := Vector3(0, 1.9, 0.44)
const SLOW := 0.46
const FAST := 0.29
const WINDOW := 0.2 ## Of one beat, to each side.
const EYE := Vector3(0, 1.66, 1.02)

var count := 0
var streak := 0
var left := 0.0
var going := false

var _beat := SLOW
var _since := 99.0
var _size := 0.0 # Of the swing.
var _stuck := 0.0
var _taps := 0
var _bag: Node3D
var _station: PropStation
var _fists: GymRingFists
var _hand := 0
var _score: Label3D
var _clock: Label3D


func _ready() -> void:
	_bag = pivot(SWIVEL)
	cylinder(0.012, 0.05, Vector3(0, 0, 0), "chrome", _bag)
	lathe([Vector2(0, 0), Vector2(0.05, 0.008), Vector2(0.088, 0.045), Vector2(0.1, 0.095), Vector2(0.09, 0.15), Vector2(0.055, 0.215), Vector2(0.026, 0.255), Vector2(0.018, 0.275), Vector2(0, 0.276)],
			Vector3(0, -0.3, 0), "#e4572e r0.34", _bag)
	for i: int in 4:
		var angle := TAU * (i + 0.5) / 4.0
		var seam: Array[Vector3] = []
		for each: Vector2 in [Vector2(0.02, 0.0), Vector2(0.0505, 0.008), Vector2(0.0888, 0.045), Vector2(0.1008, 0.095), Vector2(0.0908, 0.15), Vector2(0.0558, 0.215), Vector2(0.0265, 0.255)]:
			seam.append(Vector3(cos(angle) * each.x, each.y - 0.3, sin(angle) * each.x))
		tube(seam, 0.0016, "#8c2f16 r0.6", _bag)
	_score = words("", 0.17, Vector3(-0.56, 1.74, 0.024), Color("f1ece0"), "round")
	_clock = words("", 0.08, Vector3(-0.56, 1.6, 0.024), Color("e4572e"), "round")
	_station = station("Work the speed bag", "[A] [D] or [Space]  Hit it each time it comes back      [Esc]  Step away",
			Vector3(0.32, 0.4, 0.32), SWIVEL + Vector3(0, -0.2, 0), EYE, SWIVEL + Vector3(0, -0.14, 0))
	_station.began.connect(func() -> void:
		_fists = GymRingFists.new("#f1ece0 r0.6")
		_station.view.add_child(_fists)
		_fists.target = Vector3(0, -0.09, -0.42)
		_reset())
	_station.finished.connect(func() -> void:
		_fists.queue_free()
		_fists = null
		going = false)
	_station.pressed.connect(_pressed)
	wake_within(3.5)
	_show()


func is_busy() -> bool:
	return _station.in_use() or _size > 0.02


## One punch. True if it was in time.
func punch() -> bool:
	if _stuck > 0.0:
		return false
	if not going:
		going = true
		count = 0
		streak = 0
		left = SECONDS
		_beat = SLOW
	elif _since < _beat * (1.0 - WINDOW): # It is still on its way out.
		streak = 0
		_beat = SLOW
		_stuck = 0.3
		_size *= 0.45
		sound(S + "slap", SWIVEL, -12.0, 1.4)
		return false
	elif _since > _beat * (1.0 + WINDOW):
		streak = 0
		_beat = SLOW
	else:
		streak += 1
		_beat = maxf(_beat * 0.97, FAST)
	count += 1
	_since = 0.0
	_taps = 0
	_size = 1.12
	sound(S + "slap", SWIVEL, -15.0, 1.7)
	return true


func _process(delta: float) -> void:
	_since += delta
	_stuck = maxf(_stuck - delta, 0.0)
	var u := _since / _beat
	if u > 1.0:
		_size *= exp(-1.6 * delta)
	_bag.rotation.x = _size * sin(3.0 * PI * u) * (1.0 if u < 1.0 else 0.8)
	_bag.rotation.z = sin(_since * 23.0) * _stuck * 0.8
	var taps := floori(3.0 * u + 0.5)
	if taps > _taps and _size > 0.35:
		_taps = taps
		sound(S + "speed_%d" % (taps % 2), SWIVEL, -9.0 if taps % 3 == 1 else -13.0, randf_range(0.97, 1.03))
	if going:
		left -= delta
		if left <= 0.0:
			_finish()
		_show()


func _pressed(event: InputEvent) -> void:
	var hand := -1
	if event.is_action_pressed(&"left") or (event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT):
		hand = 0
	elif event.is_action_pressed(&"right") or (event is InputEventMouseButton and event.is_pressed()):
		hand = 1
	elif event.is_action_pressed(&"fire"):
		hand = _hand
	if hand < 0:
		return
	_hand = 1 - hand
	_fists.flick(hand)
	punch()


func _finish() -> void:
	going = false
	left = 0.0
	_stuck = 0.8
	sound(S + "bell", SWIVEL, -4.0)
	fact("gym_ring_speed_bag")
	var best := GymClub.post(self, RECORD, count)
	if best and GymClub.beats(RECORD, count, GymClub.records()[RECORD].mark):
		tell("%d. That beats the board." % count)
	else:
		tell("%d in thirty seconds.%s" % [count, " Your best yet." if best else ""])


func _reset() -> void:
	going = false
	count = 0
	left = SECONDS
	_size = 0.0
	_show()


func _show() -> void:
	_score.text = str(count)
	_clock.text = str(ceili(left)) if left > 0.0 else "0"
