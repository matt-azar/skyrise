class_name GymHallBars
extends GymHallRig
## Bars to swing on: the high bar alone, or the uneven bars. Space at the bottom
## of the swing adds to it, far enough to go right round, and Q lets go. Leaving
## one bar at speed toward another catches that one.

enum Phase { IDLE, SWING, FLY, LAND }

const ARM := 0.78 # From the bar to the eyes.
const BODY := 1.05 # From the bar to the middle of the body, for the speed of the swing.
const PUSH := 0.95
const FASTEST := 8.6

const HINT := "[Space] at the bottom of the swing  Go higher     [Q]  Let go"

@export var high_only := true

var bars: Array[Vector2] = [] ## Each bar: height, and place along z.
var phase := Phase.IDLE
var bar := 0
var angle := 0.0 ## 0 hanging still, growing forward and up.
var speed := 0.0
var giants := 0

var _turned := 0.0
var _eye := Vector3.ZERO
var _flight := Vector3.ZERO
var _tilt := 0.0
var _clock := 0.0
var _catch := -1
var _from := Transform3D.IDENTITY
var _bend: Array[Node3D] = []
var _pushed := 9.0


func _ready() -> void:
	if high_only:
		bars = [Vector2(2.62, 0)]
	else:
		bars = [Vector2(1.72, 0.72), Vector2(2.52, -0.72)]
	for spot: Vector2 in bars:
		var node := pivot(Vector3(0, spot.x, spot.y))
		var rod := cylinder(0.016 if high_only else 0.022, 2.4, Vector3.ZERO, "chrome" if high_only else "#d9b98a r0.45", node)
		rod.rotation.z = PI / 2.0
		_bend.append(node)
	open_desk("Swing on the high bar" if high_only else "Swing on the bars", HINT, Vector3(2.0, 0.7, 0.5),
			Vector3(0, minf(bars[0].x - 0.25, 1.9), bars[0].y + 0.1), Vector3(0, 1.8, 0), Vector3(0, 1.8, -1))


func _mount() -> void:
	bar = 0
	angle = -0.12
	speed = 0.5
	giants = 0
	_turned = 0.0
	_tilt = 0.0
	_pushed = 9.0
	phase = Phase.SWING
	sound("gym_hall_grab", Vector3(0, bars[0].x, bars[0].y), -8.0)
	_look()


func _dismount() -> void:
	phase = Phase.IDLE
	for node: Node3D in _bend:
		node.position.y = bars[_bend.find(node)].x


func _key(event: InputEvent) -> void:
	if phase != Phase.SWING:
		return
	if event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		push()
	elif event.is_action_pressed(&"extra"):
		let_go()


## Kicks through the bottom of the swing. It helps most there.
func push() -> void:
	if _pushed < 0.35:
		return
	_pushed = 0.0
	var share := clampf(1.3 - absf(sin(angle / 2.0)) * 1.7, 0.0, 1.0) if cos(angle) > -0.2 else 0.0
	speed += (1.0 if speed >= 0.0 else -1.0) * PUSH * share
	speed = clampf(speed, -FASTEST, FASTEST)
	sound("gym_hall_whoosh", eyes().origin, -22.0 + 12.0 * share, 0.8 + 0.05 * absf(speed))


func let_go() -> void:
	if phase != Phase.SWING:
		return
	_eye = eyes().origin
	_from = Transform3D(Basis(Vector3.RIGHT, angle), _eye)
	_flight = Vector3(0, sin(angle), -cos(angle)) * speed * BODY
	_clock = 0.0
	_catch = -1
	for other: int in bars.size():
		if other != bar and signf(bars[other].y - bars[bar].y) == signf(_flight.z) and absf(speed) > 2.2:
			_catch = other
	_flight.z = clampf(_flight.z, -2.6, 2.6)
	phase = Phase.FLY
	sound("gym_hall_bar", Vector3(0, bars[bar].x, bars[bar].y), -6.0, 1.1)


func _ride(delta: float) -> void:
	_pushed += delta
	match phase:
		Phase.SWING:
			var before := angle
			for i: int in 4:
				speed += (-PULL / BODY * sin(angle) - speed * 0.07) * delta / 4.0
				angle += speed * delta / 4.0
			_turned += angle - before
			if absf(angle) > PI:
				angle = wrapf(angle, -PI, PI)
			if absf(_turned) >= TAU:
				_turned = fmod(_turned, TAU)
				giants += 1
				desk.say_hint("Times round: %d     %s" % [giants, HINT])
				sound("gym_hall_whoosh", _eye, -8.0, 0.8)
			if before < 0.0 and angle >= 0.0 or before > 0.0 and angle <= 0.0:
				if absf(speed) > 1.4 and absf(before) < 1.0:
					sound("gym_hall_bar", Vector3(0, bars[bar].x, bars[bar].y), -24.0 + absf(speed) * 2.0, randf_range(0.92, 1.06))
			var pull := (PULL * cos(angle) + speed * speed * BODY) / 9.8 * 0.006
			_bend[bar].position = Vector3(0, bars[bar].x - pull * cos(angle), bars[bar].y - pull * sin(angle))
			_look()
		Phase.FLY:
			_clock += delta
			if _catch >= 0:
				_fly_to_bar()
			else:
				_fly(delta)
		Phase.LAND:
			_clock += delta
			var dip := 0.42 * exp(-_clock * 5.0) * cos(_clock * 5.0)
			see(Vector3(_eye.x, EYES - dip, _eye.z), Basis.IDENTITY)
			if _clock > 0.75:
				desk.leave()


func _look() -> void:
	var hang := Vector3(0, -cos(angle), -sin(angle))
	see(_bend[bar].position + hang * ARM, Basis(Vector3.RIGHT, angle))


func _fly_to_bar() -> void:
	var goal := bars[_catch]
	var ahead := signf(bars[bar].y - goal.y)
	var arrive := -0.7 * ahead # The body trails behind the hands.
	var hang := Vector3(0, goal.x - cos(arrive) * ARM, goal.y - sin(arrive) * ARM)
	var share := clampf(_clock / 0.55, 0.0, 1.0)
	var at := _from.origin.lerp(hang, share) + Vector3.UP * sin(share * PI) * 0.35
	var way := _from.basis.get_rotation_quaternion().slerp(Quaternion(Vector3.RIGHT, arrive), smoothstep(0.0, 1.0, share))
	see(at, Basis(way))
	if share >= 1.0:
		bar = _catch
		angle = arrive
		speed = 1.2 * ahead
		_turned = 0.0
		phase = Phase.SWING
		sound("gym_hall_grab", Vector3(0, goal.x, goal.y), -3.0)
		sound("gym_hall_bar", Vector3(0, goal.x, goal.y), -8.0)


func _fly(delta: float) -> void:
	_flight.y -= PULL * delta
	_eye += _flight * delta
	var level := _from.basis.get_rotation_quaternion().slerp(Quaternion.IDENTITY, smoothstep(0.0, 0.45, _clock))
	see(_eye, Basis(level))
	if _eye.y <= EYES and _flight.y < 0.0:
		var came := -_flight.y
		phase = Phase.LAND
		_clock = 0.0
		sound("gym_hall_mat", Vector3(0, 0, _eye.z), -6.0 + minf(came, 6.0))
		if not set_down(Vector3(_eye.x, 0.05, _eye.z), Vector3.FORWARD):
			set_down(Vector3(0, 0.05, 0.9 if _eye.z > 0.0 else -0.9), Vector3.FORWARD)
		judged(5.6 + giants * 0.9 + (0.8 if _flight.z < -0.8 else 0.0) + clampf(came - 2.0, 0.0, 1.5) + randf_range(-0.2, 0.3))
