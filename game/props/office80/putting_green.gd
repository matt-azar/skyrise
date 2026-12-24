extends Prop
## Brandt's carpet green. Pull the putter back and let go: how far back it goes
## is how hard it hits. The machine at the end sends the ball home.

enum Stage {IDLE, AIM, BACK, THROUGH, ROLL, RESULT, RETURN}

const BEST := "office80.putting.best"
const STREAK := "office80.putting.streak"
const PACE := 7.9 # Ball speed for each meter of back-swing.
const LONGEST := 0.42
const BACK_SPEED := 0.23
const HANDS := Vector3(0.25, 0.87, 0.05) # Where the grip is, from the ball.
const REST := Transform3D(Basis(Vector3(0, 0, 1), 0.02), Vector3(0.475, 0.935, 0.62))
const BREAKS: Array[float] = [0.0, 0.012, -0.012]
const BREAK_NAMES: Array[String] = ["Level", "Breaks left", "Breaks right"]
const PORT := Vector3(-0.381, 0.03, -1.93)
const CLOSE_CALLS: Array[String] = ["Lipped out.", "The cup considered it.", "In, then not in."]
const PRAISE: Dictionary[int, String] = {
	3: "Three in a row. The carpet has a groove worn in it.", 7: "Seven. Somebody would be clapping.",
	11: "Eleven. That ties the best of H. Brandt.", 12: "Twelve. He never told anyone he stopped at eleven.",
	18: "Eighteen. A whole round of ones.", 25: "Twenty-five. The pencil on the card has moved.",
	26: "Twenty-six. That ties I.V.", 27: "Twenty-seven. The card has run out of room."}

var streak := 0

var _station: PropStation
var _stage := Stage.IDLE
var _putt := Office80Putt.new()
var _ball: MeshInstance3D
var _putter: Node3D
var _swing: Node3D
var _dots: Node3D
var _lever: Node3D
var _counter: Label3D
var _aim := 0.0
var _turning := 0.0
var _back := 0.0
var _by_mouse := false
var _clock := 0.0
var _tee := Office80Putt.CUP.x
var _look := 0.0
var _channel := 0.0
var _rolling: AudioStreamPlayer3D


func _ready() -> void:
	streak = int(Facts.value(STREAK, 0))
	_make_carpet()
	_make_putter()
	_ball = ball(Office80Putt.BALL, Vector3.ZERO, "#f2efe6 r0.25")
	words("26", 0.012, Vector3(0, 0, Office80Putt.BALL + 0.0004), Color("a03020"), "bold", _ball)
	_dots = pivot(Vector3.ZERO)
	for i: int in 13:
		var dot := cylinder(0.0045 - i * 0.0002, 0.0008, Vector3(0, 0, -0.12 - i * 0.1), "#e9e4d0 r1 a%.2f" % (0.62 - i * 0.045), _dots)
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dots.hide()
	_lever = pivot(Vector3(0.3, 0.176, -2.03))
	cylinder(0.016, 0.012, Vector3(0, 0, 0), Office80Brandt.BRASS, _lever)
	rounded(Vector3(0.007, 0.007, 0.05), 0.003, Vector3(0, 0.008, 0.012), Office80Brandt.BRASS, _lever)
	_counter = words("0", 0.045, Vector3(0.045, 0.105, -1.965), Color("ffb060"), "terminal")
	_rolling = loop("loop_office80_ball_roll", Vector3.ZERO, -20.0, 8.0, _ball)
	_station = station("Take the putter", "Hold [Space] or click to draw back, let go to putt     [A] [D]  Aim     [Q]  Slope",
			Vector3(0.9, 0.12, 4.0), Vector3(0, 0.07, 0), Vector3(0.05, 1.5, 2.45), Vector3(0.05, 0, 0))
	_station.field_of_view = 46.0
	_station.began.connect(_take)
	_station.finished.connect(_put_back)
	_station.pressed.connect(_on_pressed)
	_set_slope(int(Facts.value("office80.putting.slope", 0)))
	_tee_up()
	_show_streak()
	set_process(false)


func _make_carpet() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var felt := ShaderMaterial.new()
	felt.shader = load("res://game/props/office80/felt.gdshader") as Shader
	tool.set_material(felt)
	var left := Office80Putt.LEFT
	var right := Office80Putt.RIGHT
	var cup := Office80Putt.CUP
	_patch(tool, left, right, 2.085, Office80Putt.RAMP_FROM)
	for i: int in 14:
		var from := lerpf(Office80Putt.RAMP_FROM, Office80Putt.RAMP_TO, i / 14.0)
		_patch(tool, left, right, from, lerpf(Office80Putt.RAMP_FROM, Office80Putt.RAMP_TO, (i + 1) / 14.0))
	_patch(tool, left, right, Office80Putt.RAMP_TO, cup.y + 0.1)
	_patch(tool, left, cup.x - 0.1, cup.y + 0.1, cup.y - 0.1)
	_patch(tool, cup.x + 0.1, right, cup.y + 0.1, cup.y - 0.1)
	_patch(tool, left, right, cup.y - 0.1, Office80Putt.BACK)
	var top := Office80Putt.height(cup.y)
	for i: int in 32: # The square around the hole.
		var corners: Array[Vector3] = []
		for angle: float in [TAU * i / 32.0, TAU * (i + 1) / 32.0]:
			var way := Vector2.from_angle(angle)
			var edge := cup + way * 0.1 / maxf(absf(way.x), absf(way.y))
			var rim := cup + way * Office80Putt.CUP_RADIUS
			corners.append(Vector3(rim.x, top, rim.y))
			corners.append(Vector3(edge.x, top, edge.y))
		Shapes._quad(tool, [corners[0], corners[1], corners[3], corners[2]], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	part(tool.commit(), Vector3.ZERO)
	var wide := Office80Putt.CUP_RADIUS
	lathe([Vector2(wide + 0.0015, top - 0.001), Vector2(wide, top - 0.004), Vector2(wide, 0.003), Vector2(0, 0.003)], Vector3(cup.x, 0, cup.y), "#e6e0cf r0.5")


func _patch(tool: SurfaceTool, left: float, right: float, near: float, far: float) -> void:
	var corners: Array[Vector3] = []
	var normals: Array[Vector3] = []
	for corner: Vector2 in [Vector2(left, near), Vector2(right, near), Vector2(right, far), Vector2(left, far)]:
		corners.append(Vector3(corner.x, Office80Putt.height(corner.y), corner.y))
		var steep := (Office80Putt.height(corner.y + 0.001) - Office80Putt.height(corner.y - 0.001)) / 0.002
		normals.append(Vector3(0, 1, -steep).normalized())
	Shapes._quad(tool, corners, normals)


## A blade putter. Its node is at the grip, which is what a stroke turns around.
func _make_putter() -> void:
	_putter = pivot(Vector3.ZERO)
	_swing = pivot(Vector3.ZERO, _putter)
	var foot := Vector3(-HANDS.x + 0.052, -HANDS.y + 0.03, -HANDS.z)
	tube([Vector3(0, 0.02, 0), foot + Vector3(0, 0.05, 0), foot], 0.0048, "chrome", _swing)
	var along := (Vector3(0, 0.02, 0) - foot).normalized()
	tube([along * 0.06, along * -0.2], 0.0125, "#1d1a18 r0.85", _swing)
	for i: int in 9:
		tube([along * (0.04 - i * 0.026), along * (0.034 - i * 0.026)], 0.0132, "#33291f r0.8", _swing)
	tube([along * -0.2, along * -0.206], 0.013, "#a03020 r0.5", _swing)
	var head := Vector3(-HANDS.x, -HANDS.y + 0.017, -HANDS.z)
	rounded(Vector3(0.112, 0.024, 0.011), 0.003, head, Office80Brandt.BRASS, _swing)
	rounded(Vector3(0.112, 0.007, 0.026), 0.003, head + Vector3(0, -0.0085, 0.013), Office80Brandt.BRASS, _swing)
	rounded(Vector3(0.018, 0.018, 0.018), 0.005, head + Vector3(0.046, 0.004, 0.002), Office80Brandt.BRASS, _swing)
	box(Vector3(0.002, 0.0006, 0.02), head + Vector3(0, -0.0046, 0.015), Office80Brandt.IVORY, _swing)
	Office80Brandt.fuse(_swing)
	_putter.transform = REST


func _set_slope(which: int) -> void:
	which = posmod(which, BREAKS.size())
	Facts.put("office80.putting.slope", which)
	_putt.tilt = BREAKS[which]
	Office80Brandt.ease_in(_lever, ^"rotation:y", [0.0, 0.7, -0.7][which], 0.2)


func _show_streak() -> void:
	_counter.text = str(streak)


func _tee_up() -> void:
	_putt.hit(Vector2(_tee, Office80Putt.TEE), 0.0, 0.0)
	_ball.position = _putt.at


func _take() -> void:
	_stage = Stage.AIM
	_look = 0.0
	_aim_at_start()
	sound("click", _putter.position, -14.0, 1.4)
	set_process(true)


func _aim_at_start() -> void:
	_aim = atan2(Office80Putt.CUP.x - _tee, Office80Putt.TEE - Office80Putt.CUP.y) + randf_range(-0.03, 0.03)
	_turning = 0.0
	_back = 0.0


func _put_back() -> void:
	_dots.hide()
	_rolling.stop()
	_swing.rotation = Vector3.ZERO
	if _stage != Stage.RETURN: # A ball on the green goes back by itself.
		_stage = Stage.IDLE
		_tee_up()
		set_process(false)
	if is_inside_tree():
		Office80Brandt.ease_in(_putter, ^"transform", REST, 0.4)


func _on_pressed(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		if _stage == Stage.AIM:
			_aim = clampf(_aim + motion.screen_relative.x * 0.00045 * Settings.mouse_sensitivity, -0.35, 0.35)
		elif _stage == Stage.BACK and (absf(motion.screen_relative.y) > 1.0 or _by_mouse):
			_by_mouse = true
			_back = clampf(_back + motion.screen_relative.y * 0.0011 * Settings.mouse_sensitivity, 0.0, LONGEST)
		return
	if _stage == Stage.AIM:
		if Office80Brandt.acts(event):
			_stage = Stage.BACK
			_by_mouse = false
			_back = 0.0
		elif event.is_action_pressed(&"extra"):
			_set_slope(int(Facts.value("office80.putting.slope", 0)) + 1)
			sound("click", _lever.position, -8.0)
			Captions.say(self, BREAK_NAMES[int(Facts.value("office80.putting.slope", 0))] + ".", 1.4)
	elif _stage == Stage.BACK and (event.is_action_released(&"fire") or event.is_action_released(&"interact")):
		stroke()


## Lets the putter go from where it is.
func stroke() -> void:
	if _back < 0.02: # Only a waggle.
		_stage = Stage.AIM
		_back = 0.0
		return
	_stage = Stage.THROUGH
	_clock = 0.0


func _process(delta: float) -> void:
	_clock += delta
	match _stage:
		Stage.AIM:
			var push := _station.stick().x
			_turning = move_toward(_turning, push * 0.06, delta * (0.09 if push != 0.0 else 0.6))
			_aim = clampf(_aim + _turning * delta, -0.35, 0.35)
		Stage.BACK:
			if not _by_mouse:
				_back = minf(_back + BACK_SPEED * delta, LONGEST)
		Stage.THROUGH: # Three times as quick down as a clock's pendulum would be.
			if _clock > 0.16:
				_strike()
		Stage.ROLL:
			_follow_ball(delta)
		Stage.RESULT:
			if _clock > 1.0:
				_send_back()
		Stage.RETURN:
			_run_home(delta)
	if _station.in_use():
		_pose_putter(delta)
		_pose_camera(delta)


func _strike() -> void:
	_putt.hit(Vector2(_tee, Office80Putt.TEE), _aim, _back * PACE)
	_stage = Stage.ROLL
	_clock = 0.0
	sound("office80_putt", _ball.position, lerpf(-16.0, -3.0, _back / LONGEST), randf_range(0.97, 1.03))
	_rolling.play()


func _follow_ball(delta: float) -> void:
	var before := _putt.at
	_putt.advance(delta)
	_ball.position = _putt.at
	_spin_ball(_putt.at - before)
	var pace := _putt.speed.length()
	_rolling.volume_db = lerpf(-40.0, -14.0, clampf(pace / 2.2, 0.0, 1.0))
	_rolling.pitch_scale = clampf(0.7 + pace * 0.25, 0.7, 1.5)
	if _putt.knock > 0.05:
		sound("office80_ball_tock", _putt.at, lerpf(-22.0, -4.0, clampf(_putt.knock, 0.0, 1.0)))
		_putt.knock = 0.0
	if _putt.result == Office80Putt.Result.ROLLING:
		return
	_rolling.stop()
	_stage = Stage.RESULT
	_clock = 0.0
	settle(_putt.result, _putt.lipped)


## Counts the putt.
func settle(result: Office80Putt.Result, lipped: bool) -> void:
	if result == Office80Putt.Result.MADE:
		streak += 1
		_ball.position = Vector3(_putt.at.x, 0.003 + Office80Putt.BALL, _putt.at.z)
		sound("office80_cup_drop", _putt.at, 0.0)
		if streak > int(Facts.value(BEST, 0)):
			Facts.put(BEST, streak)
		if PRAISE.has(streak):
			Captions.say(self, PRAISE[streak])
	else:
		if lipped:
			sound("office80_cup_lip", _putt.at, -5.0)
			Captions.say(self, CLOSE_CALLS.pick_random(), 1.8)
		elif streak >= 5:
			Captions.say(self, "%d. Then the carpet remembered it was carpet." % streak)
		if result == Office80Putt.Result.LONG:
			sound("office80_ball_tock", Vector3(_putt.at.x, 0.06, -1.95), -4.0, 0.8)
		streak = 0
	Facts.put(STREAK, streak)
	_show_streak()


func _send_back() -> void:
	_stage = Stage.RETURN
	_clock = 0.0
	_channel = 0.0
	if _putt.result == Office80Putt.Result.SHORT:
		_channel = -1.0 # The putter rakes it home.
	else:
		_ball.hide()
		sound("office80_ball_return", Vector3(-0.2, 0.1, -2.0), -4.0)


func _run_home(delta: float) -> void:
	var home := Vector3(_tee, Office80Putt.BASE + Office80Putt.BALL, Office80Putt.TEE)
	if _channel < 0.0:
		var step := (home - _ball.position).limit_length(delta * 2.4)
		_spin_ball(step)
		_ball.position += step
		if _ball.position.distance_to(home) < 0.01:
			_ready_again()
		return
	if _clock < 1.1:
		return
	if not _ball.visible:
		_ball.show()
		_ball.position = PORT
		_channel = 2.7
		_rolling.play()
		_rolling.volume_db = -20.0
	var end := Vector3(PORT.x, PORT.y, 1.86)
	if _ball.position.z < end.z and _ball.position.x < PORT.x + 0.001:
		_channel = maxf(_channel - DRAG_IN_CHANNEL * delta, 0.5)
		_ball.position.z += _channel * delta
		_spin_ball(Vector3(0, 0, _channel * delta))
		if _ball.position.z >= end.z:
			sound("office80_ball_tock", end, -8.0)
			_rolling.stop()
	else: # Round the bend and onto the carpet.
		var step := (home - _ball.position).limit_length(delta * 0.75)
		_ball.position += step
		_spin_ball(step)
		if _ball.position.distance_to(home) < 0.004:
			_ready_again()


const DRAG_IN_CHANNEL := 0.6


func _ready_again() -> void:
	_tee = Office80Putt.CUP.x + randf_range(-0.09, 0.09)
	_rolling.stop()
	if _station.in_use():
		Office80Brandt.ease_in(_ball, ^"position", Vector3(_tee, Office80Putt.BASE + Office80Putt.BALL, Office80Putt.TEE), 0.2)
		_aim_at_start()
		_stage = Stage.AIM
	else:
		_stage = Stage.IDLE
		_tee_up()
		set_process(false)


func _spin_ball(moved: Vector3) -> void:
	var flat := Vector3(moved.x, 0, moved.z)
	if flat.length() > 0.00001:
		_ball.basis = Basis(Vector3.UP.cross(flat).normalized(), flat.length() / Office80Putt.BALL) * _ball.basis.orthonormalized()


func _pose_putter(delta: float) -> void:
	var dip := 0.0
	match _stage:
		Stage.BACK:
			dip = _back
		Stage.THROUGH:
			dip = _back * (1.0 - pow(_clock / 0.16, 1.7))
		Stage.ROLL, Stage.RESULT:
			dip = -_back * 0.7 * sin(minf(_clock * 5.0, PI * 0.5)) * clampf(1.6 - _clock, 0.0, 1.0)
	_swing.rotation.x = -dip / HANDS.y
	var behind := Office80Putt.BALL + 0.007
	var turn := Basis(Vector3.UP, -_aim)
	var spot := Vector3(_tee, Office80Putt.BASE - 0.004, Office80Putt.TEE)
	var goal := Transform3D(turn, spot + turn * (HANDS + Vector3(0, 0, behind)))
	_putter.transform = _putter.transform.interpolate_with(goal, 1.0 - exp(-14.0 * delta))
	_dots.visible = _stage in [Stage.AIM, Stage.BACK]
	_dots.transform = Transform3D(turn, spot + Vector3.UP * 0.0056)


## Stands behind the ball, on its line, and looks up after it.
func _pose_camera(delta: float) -> void:
	var goal := 0.0
	if _stage in [Stage.ROLL, Stage.RESULT]:
		goal = clampf((Office80Putt.TEE - _putt.at.z) / 3.0, 0.0, 1.0)
	_look = lerpf(_look, goal, 1.0 - exp(-4.0 * delta))
	var turn := Basis(Vector3.UP, -_aim)
	var spot := Vector3(_tee, 0, Office80Putt.TEE)
	var eye := spot + turn * Vector3(-0.02, 1.48 - _look * 0.12, 0.98 - _look * 0.35)
	var focus := spot + turn * Vector3(0, 0, -1.0 - _look * 1.5)
	_station.aim(global_transform * Transform3D(Basis.looking_at(focus - eye), eye))
