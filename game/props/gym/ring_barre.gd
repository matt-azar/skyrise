extends GymRingProp
## The ballet barre. S bends the knees and W rises onto the toes, in time with a
## count of eight if you like.
##
## The origin is on the floor at the mirror. The dancer stands at +Z.

const EYE := 1.67
const COUNT: Array[Array] = [["Plié.", -1], ["And up.", 0], ["Rise.", 1], ["And down.", 0], ["Plié.", -1], ["And up.", 0], ["Rise. Stay there.", 1], ["And rest.", 0]]
const BEAT := 1.9
const STANDS := 0.86

var right := 0
var step := -1

var _rise := 0.0
var _left := 0.0
var _sway := 0.0
var _on := false
var _station: PropStation


func _ready() -> void:
	_station = station("Take the barre", "[S]  Bend your knees      [W]  Rise      [Space]  Count to eight      [Esc]  Step away",
			Vector3(2.6, 0.2, 0.2), Vector3(0, 1.02, 0.28), Vector3(0, EYE, STANDS), Vector3(0, 1.5, 0))
	_station.began.connect(func() -> void:
		step = -1
		_rise = 0.0
		set_process(true))
	_station.finished.connect(func() -> void:
		set_process(false)
		fact("gym_ring_barre"))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and step < 0:
			right = 0
			step = 0
			_call())
	set_process(false)


func _process(delta: float) -> void:
	var stick := _station.stick()
	_rise = lerpf(_rise, -signf(stick.y) if absf(stick.y) > 0.3 else 0.0, 1.0 - exp(-4.5 * delta))
	_sway = lerpf(_sway, stick.x, 1.0 - exp(-3.0 * delta))
	var y := EYE + (_rise * 0.11 if _rise > 0.0 else _rise * 0.34)
	if _rise > 0.6: # It is hard to stand still up there.
		y += sin(Time.get_ticks_msec() * 0.021) * 0.003
	_station.aim(global_transform * Transform3D(Basis.looking_at(Vector3(_sway * 0.8, 1.5 - EYE, -STANDS).normalized()), Vector3(_sway * 0.12, y, STANDS)))
	if step < 0:
		return
	_left -= delta
	if _left < 0.5 and not _on:
		_on = absf(_rise - float(COUNT[step][1])) < 0.45
	if _left > 0.0:
		return
	if _on:
		right += 1
	step += 1
	if step < COUNT.size():
		_call()
		return
	step = -1
	tell("%d of 8. %s" % [right, "Nobody saw. It was lovely." if right > 6 else "The barre has seen worse."], 4.0)


func _call() -> void:
	_on = false
	_left = BEAT
	sound(S + "step", Vector3(0, 1.2, 0), -12.0, [0.75, 1.0, 1.5, 1.0][step % 4])
	tell(COUNT[step][0], BEAT)
