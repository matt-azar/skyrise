extends Prop
## One of the two auger holes on the quarter-deck in which Ahab stood on his bone leg
## (chapter 28). Set a heel in it, take hold of a shroud, and turn.

var desk: PropStation
var turned := 0.0 ## How far round they have gone since they began.

var _yaw := 0.0
var _pitch := -0.04
var _time := 0.0
var _said := false


func _ready() -> void:
	desk = station("Set your heel in the pivot-hole", "[A] [D] or [Mouse]  Turn     [Esc]  Step out", Vector3(0.5, 0.12, 0.5), Vector3(0, 0.05, 0), Vector3(0, 1.72, 0), Vector3(1, 1.68, 0))
	desk.began.connect(_begin)
	desk.finished.connect(func() -> void:
		if is_inside_tree():
			sound("moby_works_heel", Vector3.ZERO, -8.0, 1.15))
	desk.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			var move := (event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity
			_turn(-move.x)
			_pitch = clampf(_pitch - move.y, -0.9, 0.7))


func _begin() -> void:
	_yaw = -PI / 2.0 - global_rotation.y # "looking straight out beyond the ship's ever-pitching prow"
	_pitch = -0.04
	_time = 0.0
	turned = 0.0
	_said = false
	sound("moby_works_heel")
	Captions.say(self, "The hole is made for an ivory leg. “There was an infinity of firmest fortitude...”")


func _turn(by: float) -> void:
	_yaw += by
	turned += absf(by)
	if turned > TAU and not _said:
		_said = true
		Captions.say(self, "You have turned all the way round. There is no spout in sight, only the smoke of chimneys.")


func _process(delta: float) -> void:
	if not desk.in_use():
		return
	_time += delta
	var stick := desk.stick() + Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	_turn(-stick.x * delta * 1.3)
	_pitch = clampf(_pitch - stick.y * delta * 0.6, -0.9, 0.7)
	# The bone leg holds, and the rest of you goes with the ship.
	var sway := minf(_time / 3.0, 1.0)
	var eye := Vector3(sin(_time * 0.55) * 0.035, 1.72 + cos(_time * 1.1) * 0.006, sin(_time * 0.8 + 1.0) * 0.045) * Vector3(sway, 1, sway)
	desk.aim(global_transform * Transform3D(Basis.from_euler(Vector3(_pitch, _yaw, sin(_time * 0.8 + 1.0) * 0.012 * sway)), eye))
