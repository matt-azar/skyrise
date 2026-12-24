class_name PierRollingAlley
extends PierRollingGame
## Bounding Billy, a roll-a-ball alley. Nine wooden balls go up the ramp and hop
## into rings. The origin is on the ground at the middle of the front, and the
## alley runs back along -Z.

enum Phase { AIM, ROLL, DONE }

const BALLS := 9
const START := -0.2
const PULL := 0.13 # How far the ball comes back at full strength.
const SLOW := 1.45
const FAST := 5.2
const HINT := "[A] [D]  Move     [Mouse]  Aim     Hold [Click] and pull back, or hold [Space], then let go"

@export var number := 1

var sim := PierRollingAlleySim.new()
var phase := Phase.DONE
var score := 0
var rolled := 0
var x := 0.0
var angle := 0.0
var power := 0.0

var _balls: MultiMeshInstance3D
var _spin := Basis.IDENTITY
var _last := Vector3.ZERO
var _pulling := false
var _by_mouse := false
var _pumped := 0.0
var _flags: MultiMeshInstance3D
var _raised := PackedFloat32Array()
var _values := PackedInt32Array()
var _arrow: MeshInstance3D
var _reels: PierRollingReels
var _rumble: AudioStreamPlayer3D
var _returning := PackedFloat32Array() # Balls on their way back down to the rack.


func _ready() -> void:
	remember()
	var ball := PierRollingMold.new()
	ball.ball(Vector3.ONE * PierRollingAlleySim.R * 2.0, Vector3.ZERO, "#8a5c38 r0.4", Vector3.ZERO, 18)
	ball.ring(PierRollingAlleySim.R * 0.985, 0.0011, Vector3.ZERO, "#5a3a22 r0.6", Vector3(90, 0, 0), 20)
	_balls = PierRollingMold.crowd(ball.mesh(), BALLS)
	_balls.custom_aabb = AABB(Vector3(-0.5, 0.4, -3.6), Vector3(1, 1.7, 3.8))
	add_child(_balls)
	picture("billy", Vector2(0.62, 0.39), Vector3(0, 1.88, -3.448))
	_reels = PierRollingReels.add(self, 3, Vector3(0, 1.575, -3.475), 0.1)
	_reels.clicked.connect(func() -> void: sound("pier_rolling_reel", _reels.position, -12.0, randf_range(0.95, 1.05)))
	_flags = cards(BALLS, Vector2(0.058, 0.058))
	_raised.resize(BALLS)
	_values.resize(BALLS)
	_arrow = part(PierRollingMold.new().prism([Vector2(-0.006, 0), Vector2(0.006, 0), Vector2(0.006, 0.2), Vector2(0.018, 0.2), Vector2(0, 0.26), Vector2(-0.018, 0.2), Vector2(-0.006, 0.2)], 0.001, Vector3.ZERO, "#e0c27a g0.25", Vector3(-90, 0, 0)).mesh(), Vector3.ZERO)
	_arrow.hide()
	_rumble = loop("loop_pier_rolling_ball", Vector3.ZERO, -8.0, 12.0)
	if number == 2:
		add_voice(Vector3(0, 2.2, -3.4))
	open_desk("Play Bounding Billy", Vector3(0.78, 0.7, 1.1), Vector3(0, 1.0, -0.5))
	desk.hint = HINT
	desk.began.connect(_begin)
	desk.finished.connect(_stop)
	desk.pressed.connect(_on_pressed)
	_draw(0.0)
	set_process(false)


func _begin() -> void:
	look_from(Vector3(0, 1.6, 0.85), Vector3(0, 0.74, -2.15), 3.0, true)
	desk.field_of_view = 52.0
	_new_game()
	set_process(true)


## A ball that is rolling finishes by itself, for nothing.
func _stop() -> void:
	_arrow.hide()
	_pulling = false
	phase = Phase.DONE


func _new_game() -> void:
	score = 0
	rolled = 0
	_returning.clear()
	_raised.fill(0.0)
	_values.fill(-1)
	_reels.turn_to(0)
	sound("pier_rolling_rack", Vector3(0, 0.6, -0.1), -5.0)
	_line_up()
	desk.say_hint(HINT)


func _line_up() -> void:
	phase = Phase.AIM
	power = 0.0
	_pulling = false
	disarm()
	look_from(Vector3(0, 1.6, 0.85), Vector3(0, 0.74, -2.15), 3.0)


func _on_pressed(event: InputEvent) -> void:
	if phase == Phase.DONE:
		if is_press(event) and rolled >= BALLS:
			_new_game()
		return
	if phase != Phase.AIM:
		return
	var moved := dots(event)
	if _pulling and _by_mouse:
		power = clampf(power + moved.y * 0.0042, 0.0, 1.0)
		angle = clampf(angle - moved.x * 0.00012, -0.13, 0.13)
	else:
		angle = clampf(angle - moved.x * 0.00028, -0.13, 0.13)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if phase == Phase.AIM:
		_take_aim(delta)
	elif phase == Phase.ROLL or sim.state != PierRollingAlleySim.GONE and sim.speed != Vector3.ZERO:
		_roll(delta)
	for i: int in range(_returning.size() - 1, -1, -1):
		_returning[i] += delta
		if _returning[i] > 1.6:
			_returning.remove_at(i)
	_draw(delta)
	move_camera(delta)
	if not desk.in_use() and phase == Phase.DONE and _returning.is_empty() and (sim.state == PierRollingAlleySim.GONE or sim.speed == Vector3.ZERO):
		_rumble.stop()
		set_process(false)


func _take_aim(delta: float) -> void:
	var room := PierRollingAlleySim.HALF - PierRollingAlleySim.R - 0.01
	var stick := desk.stick()
	x = clampf(x + stick.x * 0.35 * delta, -room, room)
	var firing := is_firing()
	if firing and not _pulling:
		_pulling = true
		_by_mouse = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		_pumped = 0.0
		power = 0.0
	if _pulling and not _by_mouse and firing: # Held keys swing the strength up and down.
		_pumped += delta * 0.62
		power = pingpong(_pumped, 1.0)
	if _pulling and not firing:
		_pulling = false
		if power > 0.04:
			roll_ball(lerpf(SLOW, FAST, power))
		else:
			disarm()


func roll_ball(pace: float) -> void:
	phase = Phase.ROLL
	_last = Vector3(x, PierRollingAlleySim.TOP + PierRollingAlleySim.R, START)
	sim.roll(x, angle, pace)
	rolled += 1
	sound("pier_rolling_release", _last, -8.0, randf_range(0.95, 1.05))
	_rumble.play(randf())
	look_from(Vector3(0, 1.56, -0.35), Vector3(0, 1.02, -2.9), 1.5)


func _roll(delta: float) -> void:
	var was := sim.state
	sim.advance(delta)
	for knock_: Array in sim.knocks:
		var hard: float = knock_[0]
		var id := {"rim": "pier_rolling_rim", "board": "pier_rolling_cork", "wall": "pier_rolling_wall"}[knock_[1]] as String
		knock(id, sim.at, hard, 3.0, -1.0)
	sim.knocks.clear()
	var moved := sim.at - _last
	_last = sim.at
	if moved.length() > 0.00001:
		var axis := Vector3.UP.cross(moved)
		if axis.length() > 0.00001:
			_spin = (Basis(axis.normalized(), moved.length() / PierRollingAlleySim.R) * _spin).orthonormalized()
	_rumble.position = sim.at
	_rumble.volume_db = -26.0 + 16.0 * clampf(sim.speed.length() / 4.0, 0.0, 1.0) if sim.state != PierRollingAlleySim.AIR else -80.0
	if was == PierRollingAlleySim.LANE and sim.state == PierRollingAlleySim.AIR:
		knock("pier_rolling_wall", sim.at, 1.0, 3.0, -4.0)
	if sim.state == PierRollingAlleySim.GONE:
		_rumble.stop()
		_count()


func _count() -> void:
	if phase != Phase.ROLL: # Nobody is playing any more.
		return
	if sim.points < 0: # It came back down the lane, so it may go again.
		rolled -= 1
		sound("pier_rolling_wall", sim.at, -10.0)
		_line_up()
		return
	score += sim.points
	_values[rolled - 1] = sim.points
	_returning.append(0.0)
	_reels.turn_to(score)
	sound("pier_rolling_sink", sim.at, -5.0, randf_range(0.95, 1.05))
	sound("pier_rolling_flag", Vector3(0, 1.45, -3.4), -9.0)
	if sim.points >= 50:
		sound("pier_rolling_chime", Vector3(0, 1.7, -3.4), -5.0, 1.2 if sim.points == 100 else 1.0)
	if sim.points == 100 and voice != null:
		say("alley_hundred")
	if rolled < BALLS:
		_line_up()
		return
	phase = Phase.DONE
	var tickets := 1
	for step: Vector2i in [Vector2i(130, 2), Vector2i(180, 3), Vector2i(230, 5), Vector2i(290, 7), Vector2i(360, 9), Vector2i(450, 12), Vector2i(600, 15)]:
		if score >= step.x:
			tickets = step.y
	var words := pay_out("roll_a_ball", score, tickets)
	desk.say_hint("Score: %s.     [Click]  Nine more     [Esc]  Leave" % words)
	look_from(Vector3(0, 1.56, -0.3), Vector3(0, 1.4, -3.0), 1.5)


## Balls that wait lie in the trough at the right, and the one in play is drawn
## where it is.
func _draw(delta: float) -> void:
	var many := _balls.multimesh
	var waiting := BALLS - rolled - (1 if phase == Phase.AIM else 0)
	var flying := phase == Phase.ROLL or (sim.state != PierRollingAlleySim.GONE and sim.speed != Vector3.ZERO)
	for i: int in BALLS:
		var place := Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, 0.5, -1))
		if i < waiting:
			place = Transform3D(Basis(Vector3.UP, i * 1.3) * Basis(Vector3.RIGHT, i * 0.9), Vector3(0.352, PierRollingAlleySim.TOP + 0.041, -0.12 - i * 0.079))
		elif i == waiting and phase == Phase.AIM:
			place = Transform3D(_spin, Vector3(x, PierRollingAlleySim.TOP + PierRollingAlleySim.R, START + PULL * power))
		elif i == waiting and flying:
			place = Transform3D(_spin, sim.at)
		many.set_instance_transform(i, place)
	_arrow.visible = phase == Phase.AIM and desk.in_use()
	if _arrow.visible:
		_arrow.transform = Transform3D(Basis(Vector3.UP, angle) * Basis.from_scale(Vector3(1, 1, 0.55 + power * 1.9)), Vector3(x, PierRollingAlleySim.TOP + 0.004, START - 0.05))
	for i: int in BALLS:
		var goal := 1.0 if _values[i] > 0 and i < rolled and (phase != Phase.ROLL or i < rolled - 1) else 0.0
		_raised[i] = move_toward(_raised[i], goal, delta * 6.0) if delta > 0.0 else goal
		var hinge := Vector3(-0.272 + i * 0.068, 1.455, -3.432)
		var turned := Basis(Vector3.RIGHT, (1.0 - _raised[i]) * 1.9)
		set_card(_flags, i, str(_values[i]) if _values[i] > 0 else "", Transform3D(turned, hinge + turned * Vector3(0, 0.03, 0)))
