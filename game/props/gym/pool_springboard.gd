extends Prop
## The one-meter springboard. It throws the diver higher each time they jump
## with it, and the judges like height.

const TOP := 0.95 # Height of the board over the deck.
const FULCRUM := -0.1
const TAIL := 0.88
const TIP := -2.12
const EYES := 1.67
const HIGHEST := 5.4 # Meters a second.
const EARLY := 0.16 # Seconds before landing that a press still counts.
const CONTACT := 0.42

var _plank: Node3D
var _station: PropStation
var _dive: GymPoolDive
var _height := 0.0
var _speed := 0.0
var _bend := 0.0 # Of the tip, in meters down.
var _bend_speed := 0.0
var _contact := -1.0
var _landed := 0.0
var _pressed := 1.0 # Seconds since Space.
var _wants := ""
var _on_board := false
var _best := 0.0


func _ready() -> void:
	_plank = pivot(Vector3(0, TOP - 0.03, FULCRUM))
	var long := TAIL - TIP
	var middle := (TAIL + TIP) / 2.0 - FULCRUM
	rounded(Vector3(0.5, 0.045, long), 0.015, Vector3(0, 0, middle), GymClub.WHITE, _plank)
	box(Vector3(0.46, 0.004, long - 0.1), Vector3(0, 0.0235, middle), "#7fb9e0 r0.95", _plank)
	box(Vector3(0.5, 0.047, 0.12), Vector3(0, 0, TIP - FULCRUM + 0.12), GymClub.COBALT, _plank)
	Blocks.add_shape(self, "Plank", Vector3(0.5, 0.05, long), Vector3(0, TOP - 0.03, (TAIL + TIP) / 2.0))
	_station = station("Climb onto the springboard", "[Space]  Bounce     [W]  Dive     [S]  Dive backward     [D]  Cannonball     [Esc]  Climb down",
			Vector3(0.7, 1.5, 0.6), Vector3(0, 0.75, 0.95), Vector3(0, TOP + EYES, TIP + 0.25), Vector3(0, TOP + 0.6, TIP - 5.0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_on_began)
	_dive = GymPoolDive.new()
	_dive.pool = GymPool.of(self)
	add_child(_dive)
	set_process(false)


func _on_began() -> void:
	_height = 0.0
	_speed = 0.0
	_contact = -1.0
	_wants = ""
	_on_board = true
	_best = 0.0
	_bend_speed += 1.2
	GymPoolDive.explain(self)
	set_process(true)


func _on_pressed(event: InputEvent) -> void:
	if not _on_board or event.is_echo() or not event.is_pressed():
		return
	if event.is_action_pressed(&"fire"):
		_pressed = 0.0
	elif event.is_action_pressed(&"forward"):
		_wants = "forward"
	elif event.is_action_pressed(&"back"):
		_wants = "back"
	elif event.is_action_pressed(&"right"):
		_wants = "bomb"


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_pressed += delta
	if _on_board and not _station.in_use():
		_on_board = false
	if _on_board:
		_ride(delta)
	else:
		# The board goes on shaking by itself for a while.
		_bend_speed += (-_bend * 420.0 - _bend_speed * 3.2) * delta
		_bend += _bend_speed * delta
		if absf(_bend) < 0.001 and absf(_bend_speed) < 0.02:
			_bend = 0.0
			set_process(false)
	_plank.rotation.x = -_bend / (FULCRUM - TIP)


func _ride(delta: float) -> void:
	if _contact < 0.0 and _speed == 0.0 and _height <= 0.0: # Standing still
		_bend_speed += ((0.06 - _bend) * 260.0 - _bend_speed * 9.0) * delta
		_bend += _bend_speed * delta
		if _pressed < 0.1 or not _wants.is_empty():
			_contact = 0.0
			_landed = 1.3
	elif _contact >= 0.0: # The board goes down and comes back up.
		_contact += delta
		_bend = 0.06 + sin(PI * clampf(_contact / CONTACT, 0.0, 1.0)) * (0.07 + _landed * 0.075)
		if _contact >= CONTACT:
			_take_off()
	else:
		_speed -= GymPoolDive.PULL * delta
		_height += _speed * delta
		_bend = move_toward(_bend, 0.0, delta * 3.0)
		if _height <= 0.0:
			_landed = -_speed
			_height = 0.0
			_contact = 0.0
			sound("gym_pool_board" if _landed < 3.0 else "gym_pool_board_hard", Vector3(0, TOP, TIP), -10.0 + _landed * 1.6, randf_range(0.96, 1.04))
	if _on_board:
		var eye := Vector3(0, TOP + EYES + _height - _bend, TIP + 0.25)
		_station.aim(global_transform * Transform3D(Basis(Vector3.RIGHT, -0.16 - clampf(_height, 0.0, 1.4) * 0.12), eye))


func _take_off() -> void:
	_contact = -1.0
	var in_time := _pressed < CONTACT + EARLY
	_speed = minf(_landed + 0.95, HIGHEST) if in_time else _landed * 0.62
	if not _wants.is_empty():
		_leap()
		return
	if _speed < 0.7:
		_speed = 0.0
		return
	_best = maxf(_best, _speed * _speed / (2.0 * GymPoolDive.PULL))
	if in_time:
		sound("gym_pool_board", Vector3(0, TOP, TIP), -12.0, 1.15)


func _leap() -> void:
	_on_board = false
	var pool := GymPool.of(self)
	var up := maxf(_speed, 2.4)
	var ahead := {"forward": 1.9, "back": 1.3, "bomb": 1.5}[_wants] as float
	_bend_speed = -4.0
	sound("gym_pool_board_hard", Vector3(0, TOP, TIP), -4.0)
	var yaw := PI if _wants != "back" else 0.0 # Going backward, they face the board.
	_dive.begin(_station, pool.to_local(_station.view.global_position), Vector3(0, up, ahead), yaw, _wants)
