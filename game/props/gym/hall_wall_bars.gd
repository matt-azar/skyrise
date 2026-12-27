extends GymHallRig
## Wall bars. W and S climb them, and Space at the top hangs and lifts the legs.

const TOP := 2.55
const DOWN := 0.12 # The legs have to be this low before another lift counts.
const KEYS := "[W] [S]  Climb     [Space]  Hang and lift your legs     [Q]  Get down"

var lifts := 0

var _height := EYES
var _hanging := false
var _legs := 0.0
var _legs_speed := 0.0
var _step := 0.0


func _ready() -> void:
	look_limit = Vector2(2.6, 1.0)
	open_desk("Climb the wall bars", KEYS, Vector3(2.6, 1.6, 0.3),
			Vector3(0, 1.3, 0.15), Vector3(0, EYES, 0.6), Vector3(0, EYES, 0))


func _mount() -> void:
	_height = EYES
	_hanging = false
	_legs = 0.0
	lifts = 0
	desk.say_hint(KEYS)


func _key(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		sound("gym_hall_mat", Vector3(0, 0, 0.6), -12.0)
		desk.leave()
	elif event.is_action_pressed(&"fire"):
		if not _hanging:
			_hanging = true
			_height = maxf(_height, 2.1)
			turn = Vector2.ZERO
		elif _legs > DOWN or _legs_speed > 0.0: # They are up, or on the way.
			return
		_legs_speed = 3.2
		lifts += 1
		desk.say_hint("Lifts: %d     [Space]  Lift when your legs are down     [W] [S]  Climb     [Q]  Get down" % lifts)
		sound("gym_hall_wood", Vector3(0, _height, 0), -16.0, randf_range(0.9, 1.1))
	elif event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		_hanging = false


func _ride(delta: float) -> void:
	var way := -desk.stick().y
	if absf(way) > 0.1 and not _hanging:
		_height = clampf(_height + way * 0.9 * delta, EYES, TOP + 0.35)
		_step += absf(way) * delta / 0.3
		if _step > 1.0 and _height > EYES and _height < TOP + 0.35:
			_step = 0.0
			sound("gym_hall_wood", Vector3(0, _height, 0), -18.0, randf_range(0.9, 1.1))
	_legs_speed += (-_legs * 14.0 - _legs_speed * 4.0) * delta
	_legs = maxf(_legs + _legs_speed * delta, 0.0)
	if _hanging: # Back against the bars, looking out over the hall.
		see(Vector3(0, _height - 0.02 * _legs, 0.36 + 0.06 * _legs), Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.16 * _legs))
	else:
		see(Vector3(0.02 * sin(_height * 10.0), _height, 0.52), Basis.IDENTITY)
