extends Prop
## The low springboard. Each jump that is timed with the board goes higher. The pool is at -Z.

const TOP := 0.46 # Height of the board over the deck.
const FULCRUM := 0.3
const TIP := -1.2
const TAIL := 1.2
const EYES := 1.67
const PULL := 9.8
const HIGHEST := 4.4
const CONTACT := 0.38
const EARLY := 0.16 # Seconds before landing that a press still counts.
const SURFACE := -0.1

var _plank: Node3D
var _station: PropStation
var _height := 0.0
var _speed := 0.0
var _bend := 0.0
var _bend_speed := 0.0
var _contact := -1.0
var _landed := 0.0
var _pressed := 1.0 # Seconds since Space.
var _wants := ""
var _flying := -1.0 # Seconds in the air on the way to the water, or below 0.
var _gliding := -1.0
var _at := Vector3.ZERO
var _way := Vector3.ZERO
var _pitch := 0.0


func _ready() -> void:
	_plank = pivot(Vector3(0, TOP - 0.025, FULCRUM))
	var long := TAIL - TIP
	rounded(Vector3(0.46, 0.04, long), 0.014, Vector3(0, 0, (TAIL + TIP) / 2.0 - FULCRUM), "#ecdcb6 r0.4", _plank)
	box(Vector3(0.42, 0.004, long - 0.1), Vector3(0, 0.021, (TAIL + TIP) / 2.0 - FULCRUM), "#2fa39b r0.95", _plank)
	box(Vector3(0.46, 0.042, 0.1), Vector3(0, 0, TIP - FULCRUM + 0.1), "#c8452f r0.45", _plank)
	Blocks.add_shape(self, "Plank", Vector3(0.46, 0.05, long), Vector3(0, TOP - 0.025, (TAIL + TIP) / 2.0))
	_station = station("Step onto the board", "[Space]  Bounce     [W]  Dive     [D]  Cannonball     [Esc]  Step down",
			Vector3(0.7, 0.9, 0.7), Vector3(0, 0.45, 1.35), Vector3(0, TOP + EYES, TIP + 0.2), Vector3(0, TOP + 0.7, TIP - 4.0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_height = 0.0
		_speed = 0.0
		_contact = -1.0
		_flying = -1.0
		_gliding = -1.0
		_wants = ""
		_bend_speed = 1.2
		set_process(true))
	set_process(false)


func _on_pressed(event: InputEvent) -> void:
	if _flying >= 0.0 or _gliding >= 0.0 or event.is_echo() or not event.is_pressed():
		return
	if event.is_action_pressed(&"fire"):
		_pressed = 0.0
	elif event.is_action_pressed(&"forward"):
		_wants = "dive"
	elif event.is_action_pressed(&"right"):
		_wants = "bomb"


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_pressed += delta
	var busy := _station.in_use()
	if busy and _gliding >= 0.0:
		_glide(delta)
	elif busy and _flying >= 0.0:
		_fly(delta)
	elif busy:
		_ride(delta)
	if not busy or _flying >= 0.0 or _gliding >= 0.0: # The board goes on shaking by itself.
		_bend_speed += (-_bend * 420.0 - _bend_speed * 3.2) * delta
		_bend += _bend_speed * delta
		if not busy and absf(_bend) < 0.001 and absf(_bend_speed) < 0.02:
			_bend = 0.0
			set_process(false)
	_plank.rotation.x = -_bend / (FULCRUM - TIP)


func _ride(delta: float) -> void:
	if _contact < 0.0 and _speed == 0.0 and _height <= 0.0: # Standing still
		_bend_speed += ((0.05 - _bend) * 260.0 - _bend_speed * 9.0) * delta
		_bend += _bend_speed * delta
		if _pressed < 0.1 or not _wants.is_empty():
			_contact = 0.0
			_landed = 1.3
	elif _contact >= 0.0: # Down, and back up
		_contact += delta
		_bend = 0.05 + sin(PI * clampf(_contact / CONTACT, 0.0, 1.0)) * (0.05 + _landed * 0.055)
		if _contact >= CONTACT:
			_take_off()
	else:
		_speed -= PULL * delta
		_height += _speed * delta
		_bend = move_toward(_bend, 0.0, delta * 3.0)
		if _height <= 0.0:
			_landed = -_speed
			_height = 0.0
			_contact = 0.0
			sound("gym_pool_board" if _landed < 3.0 else "gym_pool_board_hard", Vector3(0, TOP, TIP), -10.0 + _landed * 1.6, randf_range(0.96, 1.04))
	if _flying < 0.0:
		_station.aim(global_transform * Transform3D(Basis(Vector3.RIGHT, -0.16 - clampf(_height, 0.0, 1.4) * 0.12), Vector3(0, TOP + EYES + _height - _bend, TIP + 0.2)))


func _take_off() -> void:
	_contact = -1.0
	var in_time := _pressed < CONTACT + EARLY
	_speed = minf(_landed + 0.9, HIGHEST) if in_time else _landed * 0.62
	if not _wants.is_empty():
		_flying = 0.0
		_at = Vector3(0, TOP + EYES + _height, TIP + 0.2)
		_way = Vector3(0, maxf(_speed, 2.3), -1.5 if _wants == "dive" else -1.2)
		_pitch = -0.16
		_bend_speed = -4.0
		sound("gym_pool_board_hard", Vector3(0, TOP, TIP), -4.0)
	elif _speed < 0.7:
		_speed = 0.0


func _fly(delta: float) -> void:
	_flying += delta
	_way.y -= PULL * delta
	_at += _way * delta
	var goal := -1.35 if _wants == "dive" else -0.45
	_pitch = lerpf(_pitch, goal, 1.0 - exp(-3.6 * delta))
	_station.aim(global_transform * Transform3D(Basis(Vector3.RIGHT, _pitch), _at))
	if _at.y > SURFACE + 0.05:
		return
	_flying = -1.0
	_gliding = 0.0
	var pool := CasinoPoolBasin.of(self)
	if pool != null:
		pool.splash(pool.to_local(to_global(_at)), 1.6 if _wants == "bomb" else 0.7)
	if _wants == "bomb":
		Captions.say(self, "A cannonball. Somewhere below, a drink slides along the bar.", 3.5)
	_way = Vector3(0, -2.6 if _wants == "dive" else -1.4, -1.3)


## Under water the speed runs out while the body levels off.
func _glide(delta: float) -> void:
	_gliding += delta
	_way *= exp(-1.8 * delta)
	_at += _way * delta
	_at.y = maxf(_at.y, SURFACE - 1.5)
	_pitch = lerpf(_pitch, -0.1, 1.0 - exp(-2.6 * delta))
	_station.aim(global_transform * Transform3D(Basis(Vector3.RIGHT, _pitch), _at))
	if _gliding < 0.8:
		return
	_gliding = -1.0
	var player := _station.player
	player.place(to_global(_at - Vector3.UP * (Player.STAND_HEIGHT - Player.EYE_BELOW_TOP)), global_rotation.y, _pitch)
	_station.leave()
	player.velocity = global_basis * _way
