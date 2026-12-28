class_name MobyInnSkittles
extends Prop
## Skittles in the back of the public room. Nine pins, three throws, and all nine go
## up again if they fall early, so twenty-seven is the most there can be.

enum { AIM, ROLL }

const PINS := 9
const GAP := 0.235
const FAR := -4.05 # The middle pin.
const BALL := 0.085
const PIN := 0.046 # Radius.
const FALLEN := 0.125 # How far a falling pin sweeps.
const EDGE := 0.525
const END := -4.92
const HEAVY := 3.4 # The ball, to a pin's 1.
const DECK := 0.022

var state := AIM
var throws := 0
var score := 0

var _station: PropStation
var _pins: Array[Node3D] = []
var _homes: Array[Vector3] = []
var _standing: Array[bool] = []
var _speeds: Array[Vector2] = [] # Of each pin over the boards, x and z.
var _falls: Array[Vector2] = [] # The way each goes over.
var _tilts: Array[float] = []
var _ball: Node3D
var _ball_mesh: MeshInstance3D
var _ball_speed := Vector2.ZERO
var _arrow: Node3D
var _slate: Label3D
var _rolling: AudioStreamPlayer3D
var _x := 0.0
var _turn := 0.0
var _power := 0.0
var _is_drawing := false
var _clock := 0.0
var _last_clack := 0.0


func _ready() -> void:
	remember()
	add_to_group(MobyInnParts.SLATE)
	var shape := HotelParts.shared("moby_inn_pin", func() -> Array:
		return [HotelParts.lathe([Vector2(0, 0), Vector2(0.032, 0), Vector2(0.036, 0.01), Vector2(0.052, 0.10), Vector2(0.046, 0.165), Vector2(0.024, 0.215), Vector2(0.021, 0.235), Vector2(0.034, 0.27), Vector2(0.026, 0.305), Vector2(0, 0.312)] as Array[Vector2], 0, 0, 0, "#8f744c r0.5"), HotelParts.lathe([Vector2(0.0240, 0), Vector2(0.0262, 0.006), Vector2(0.0240, 0.012)] as Array[Vector2], 0, 0.215, 0, "#6a2f24 r0.6")])
	for i: int in PINS:
		var row := i / 3 - 1
		var file := i % 3 - 1
		# A diamond with one corner toward the player.
		var home := Vector3(FAR + (row + file) * GAP * 0.72, DECK, (row - file) * GAP * 0.72)
		_homes.append(home)
		_standing.append(true)
		_speeds.append(Vector2.ZERO)
		_falls.append(Vector2.LEFT)
		_tilts.append(0.0)
		var pin := pivot(home)
		part(shape, Vector3.ZERO, pin).visibility_range_end = 0.0
		_pins.append(pin)
	_ball = pivot(Vector3.ZERO)
	_ball_mesh = part(HotelParts.shared("moby_inn_ball", func() -> Array: return [HotelParts.lathe(_round(BALL), 0, -BALL, 0, "#4a2f1c r0.35"), HotelParts.lathe([Vector2(BALL - 0.002, 0), Vector2(BALL + 0.0012, 0.005), Vector2(BALL - 0.002, 0.01)] as Array[Vector2], 0, -0.005, 0, "#8f744c r0.5")]), Vector3.ZERO, _ball)
	_ball_mesh.visibility_range_end = 0.0
	_arrow = pivot(Vector3(-0.2, DECK + 0.003, 0))
	for i: int in 5:
		box(Vector3(0.10, 0.002, 0.016), Vector3(-0.18 - i * 0.19, 0, 0), "#e0d8c0 r1", _arrow)
	_arrow.hide()
	_station = station("Play at skittles", "[A] [D]  Move      Mouse  Aim      Hold and let go [Space]  Throw", Vector3(0.5, 0.35, 1.1), Vector3(-0.1, 0.18, 0), Vector3(1.05, 1.45, 0.0), Vector3(-2.3, 0.1, 0))
	_station.field_of_view = 54.0
	_station.began.connect(_on_began)
	_station.finished.connect(_on_finished)
	_station.pressed.connect(func(event: InputEvent) -> void:
		var motion := event as InputEventMouseMotion
		if motion != null and state == AIM:
			_turn = clampf(_turn - motion.screen_relative.x * 0.0006, -0.16, 0.16))
	_rolling = loop("loop_moby_inn_roll", Vector3.ZERO, -8.0, 14.0, _ball)
	# The scores, on the end wall of the alley
	part(HotelParts.shared("moby_inn_score_slate", func() -> Array:
		var made: Array = [HotelParts.box(0.02, 0.62, 0.84, -0.005, 0, 0, "#2e2014 r0.85"), HotelParts.box(0.012, 0.54, 0.76, 0.01, 0.04, 0, "#141618 r0.95")]
		for y: float in [0.0, 0.575]: # Its frame, a ledge for the chalk, and two battens behind
			made.append(HotelParts.box(0.034, 0.045, 0.86, 0.008, y, 0, "#4a3019 r0.7", 0.006))
		for z: float in [-0.405, 0.405]:
			made.append(HotelParts.box(0.03, 0.532, 0.045, 0.007, 0.044, z, "#4a3019 r0.7", 0.006))
		for y: float in [0.1, 0.46]:
			made.append(HotelParts.box(0.016, 0.06, 0.8, -0.022, y, 0, "#3a2717 r0.85", 0.004))
		made.append(HotelParts.box(0.045, 0.012, 0.8, 0.035, 0.01, 0, "#4a3019 r0.7", 0.004))
		made.append(HotelParts.box(0.012, 0.012, 0.055, 0.042, 0.022, 0.19, "#d8dad2 r0.9", 0.004))
		return made), Vector3(-5.05, 1.22, 0))
	_slate = words("", 0.046, Vector3(-5.028, 1.53, 0), Color("d8dad2"), "hand")
	_slate.rotation.y = PI / 2.0
	var ship := Pequod.of(self)
	if ship != null:
		ship.restored.connect(refresh)
	refresh()
	_reset_ball()
	set_physics_process(false)


func capture() -> Variant:
	return null # The best score is in the ship's memory.


func restore(_state: Variant) -> void:
	pass


func refresh() -> void:
	var ship := Pequod.of(self)
	var best := int(ship.memory.get("inn_skittles", 0)) if ship != null else 0
	_slate.text = "SKITTLES, OF 27\nBulkington  22\nJonah  19\nQueequeg  27\nYou  %s" % (str(best) if best > 0 else "–")


func standing() -> int:
	return _standing.count(true)


func _on_began() -> void:
	if state == AIM and throws == 0:
		_set_up()
	_arrow.visible = state == AIM
	set_physics_process(true)


func _on_finished() -> void:
	_arrow.hide()
	_is_drawing = false
	_power = 0.0


func _set_up() -> void:
	for i: int in PINS:
		var pin := _pins[i]
		pin.transform = Transform3D(Basis.IDENTITY, _homes[i])
		_speeds[i] = Vector2.ZERO
		_tilts[i] = 0.0
		pin.show()
		_standing[i] = true


func _reset_ball() -> void:
	state = AIM
	_ball_speed = Vector2.ZERO
	_ball.position = Vector3(-0.2, DECK + BALL, _x)
	_rolling.stop()


func _physics_process(delta: float) -> void:
	if state == ROLL:
		_roll(delta)
		return
	if not _station.in_use():
		set_physics_process(false)
		return
	_x = clampf(_x - _station.stick().x * delta * 0.5, -0.40, 0.40)
	_turn = clampf(_turn - Input.get_axis(&"look_left", &"look_right") * delta * 0.15, -0.16, 0.16)
	_ball.position = Vector3(-0.2 + _power * 0.35, DECK + BALL, _x)
	_arrow.position.z = _x
	_arrow.rotation.y = _turn
	_arrow.scale.x = 0.7 + _power * 1.3
	if _station.is_held():
		_is_drawing = true
		_power = minf(_power + delta / 1.1, 1.0)
	elif _is_drawing:
		throw(_power)


## Rolls the ball from where it lies, along the chalked line.
func throw(power: float) -> void:
	_is_drawing = false
	_power = 0.0
	state = ROLL
	_clock = 0.0
	_last_clack = -1.0
	_arrow.hide()
	set_physics_process(true)
	_ball_speed = Vector2.LEFT.rotated(-_turn) * lerpf(2.2, 7.0, power)
	_rolling.play()
	sound("moby_inn_log", _ball.position, -14.0, 1.6)


func _roll(delta: float) -> void:
	_clock += delta
	var steps := 4
	for i: int in steps:
		_step(delta / steps)
	for i: int in PINS:
		if _tilts[i] > 0.0:
			# Pins go over about the edge of their foot.
			var way := Vector3(_falls[i].x, 0, _falls[i].y)
			_pins[i].basis = Basis(Vector3.UP.cross(way).normalized(), _tilts[i])
			_pins[i].position.y = DECK + sin(_tilts[i]) * 0.045
	var speed := _ball_speed.length()
	if speed > 0.01:
		_ball_mesh.global_rotate(global_basis * Vector3(_ball_speed.y, 0, -_ball_speed.x).normalized(), speed * delta / BALL)
	_rolling.volume_db = lerpf(-30.0, -7.0, clampf(speed / 4.0, 0.0, 1.0))
	var moving := speed > 0.12
	for i: int in PINS:
		moving = moving or _speeds[i].length() > 0.05 or (_tilts[i] > 0.0 and _tilts[i] < PI / 2.0)
	if moving and _clock < 7.0:
		return
	var fallen := 0
	for i: int in PINS:
		if _standing[i] and _tilts[i] > 0.0:
			_standing[i] = false
			fallen += 1
			_pins[i].hide()
	throws += 1
	score += fallen
	if throws >= 3:
		_end()
	else:
		if standing() == 0:
			Captions.say(self, "All nine down. The pins are set up again.")
			_set_up()
		else:
			Captions.say(self, "%s down. %d so far." % [["None", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine"][fallen], score])
	_reset_ball()
	_arrow.visible = _station.in_use()


func _end() -> void:
	var ship := Pequod.of(self)
	var best := int(ship.memory.get("inn_skittles", 0)) if ship != null else 0
	var verdict := "%d." % score
	if score > best:
		verdict += " It is your best score, and it goes on the slate."
		if ship != null:
			ship.memory["inn_skittles"] = score
	elif score == 0:
		verdict = "You knocked down none."
	Captions.say(self, verdict)
	fact("moby_inn_skittles")
	throws = 0
	score = 0
	_set_up()
	refresh()


## Everything slides over the boards. Whatever is knocked goes over.
func _step(delta: float) -> void:
	var ball := Vector2(_ball.position.x, _ball.position.z)
	_ball_speed = _ball_speed.move_toward(Vector2.ZERO, delta * 0.35)
	ball += _ball_speed * delta
	if absf(ball.y) > EDGE - BALL and signf(_ball_speed.y) == signf(ball.y):
		_ball_speed.y *= -0.45
		_clack(ball, 0.5)
	if ball.x < END + BALL and _ball_speed.x < 0.0:
		_clack(ball, absf(_ball_speed.x))
		_ball_speed *= -0.12 # The canvas takes it.
	_ball.position = Vector3(ball.x, DECK + BALL, clampf(ball.y, BALL - EDGE, EDGE - BALL))
	for i: int in PINS:
		if not _standing[i]:
			continue
		var at := Vector2(_pins[i].position.x, _pins[i].position.z)
		_ball_speed = _knock(i, ball, _ball_speed, BALL + PIN, HEAVY)
		for k: int in PINS:
			if k != i and _tilts[k] > 0.0 and _standing[k] and _speeds[k].length() > 0.25:
				# Its head is out in front of its foot by now.
				var foot := Vector2(_pins[k].position.x, _pins[k].position.z)
				_speeds[k] = _knock(i, foot + _falls[k] * sin(_tilts[k]) * 0.17, _speeds[k], PIN + lerpf(PIN, FALLEN, sin(_tilts[k])) * 0.8, 0.9)
		if _tilts[i] > 0.0:
			_tilts[i] = minf(_tilts[i] + delta * (1.2 + _tilts[i] * 6.0), PI / 2.0)
		_speeds[i] = _speeds[i].move_toward(Vector2.ZERO, delta * 3.2)
		at += _speeds[i] * delta
		if absf(at.y) > EDGE - PIN and signf(at.y) == signf(_speeds[i].y):
			_speeds[i].y *= -0.4
		if at.x < END + PIN and _speeds[i].x < 0.0:
			_speeds[i] *= Vector2(-0.15, 0.4)
		_pins[i].position.x = at.x
		_pins[i].position.z = clampf(at.y, PIN - EDGE, EDGE - PIN)


## Something that weighs `mass` pins, at `from`, may hit pin `i`. Returns its new speed.
func _knock(i: int, from: Vector2, speed: Vector2, reach: float, mass: float) -> Vector2:
	var apart := Vector2(_pins[i].position.x, _pins[i].position.z) - from
	if apart.length_squared() > reach * reach or apart.is_zero_approx():
		return speed
	var way := apart.normalized()
	var closing := (speed - _speeds[i]).dot(way)
	if closing <= 0.02:
		return speed
	var push := closing * 1.45 * mass / (mass + 1.0)
	_speeds[i] += way * push
	if _tilts[i] <= 0.0:
		_tilts[i] = 0.12
		_falls[i] = _speeds[i].normalized()
	_clack(from, closing)
	return speed - way * push / mass


func _clack(at: Vector2, force: float) -> void:
	if _clock - _last_clack > 0.05:
		_last_clack = _clock
		sound("moby_inn_pins_%d" % (randi() % 3), Vector3(at.x, 0.2, at.y), lerpf(-18.0, -5.0, clampf(force / 4.0, 0.0, 1.0)), randf_range(0.92, 1.1))


static func _round(radius: float) -> Array[Vector2]:
	var outline: Array[Vector2] = []
	for i: int in 13:
		var a := PI * i / 12.0
		outline.append(Vector2(sin(a) * radius, radius - cos(a) * radius))
	return outline
