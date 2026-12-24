extends PenthouseTerraceProp
## A putting green with three cups and a low hill in it. Nine putts make a card.
## The green runs along X; its middle is the origin.

const HALF := Vector2(2.6, 0.95)
const BALL := 0.0214
const CUP := 0.054
const LIFT := 0.016
const CUPS: Array[Vector2] = [Vector2(2.1, 0.45), Vector2(1.85, -0.5), Vector2(-2.05, -0.05)]
## Start and cup for each hole.
const HOLES: Array[Array] = [
	[Vector2(-1.0, 0.3), 0], [Vector2(-1.6, -0.5), 1], [Vector2(0.6, 0.6), 2], [Vector2(-2.2, 0.6), 0], [Vector2(-2.3, -0.7), 1],
	[Vector2(2.2, -0.05), 2], [Vector2(-2.2, -0.6), 0], [Vector2(-0.6, 0.7), 1], [Vector2(2.3, 0.75), 2],
]
const PAR := 18
const HILL := Vector2(0.15, 0.0)

var best := 0

var _station: PropStation
var _ball: MeshInstance3D
var _putter: Node3D
var _arrow: MeshInstance3D
var _hole := 0
var _strokes := 0
var _at := Vector2.ZERO
var _speed := Vector2.ZERO
var _aim := 0.0
var _power := 0.0
var _rolling := false
var _lost := false
var _last := Vector2.ZERO
var _flags: Array[Node3D] = []


func _ready() -> void:
	remember()
	for i: int in CUPS.size():
		cylinder(CUP, 0.002, _on_green(CUPS[i]) + Vector3.UP * 0.0012, "#050505 r1")
		var flag := pivot(_on_green(CUPS[i]))
		cylinder(0.004, 0.42, Vector3(0, 0.21, 0), "pent_brass", flag)
		part(Shapes.prism(PackedVector2Array([Vector2(0, 0.42), Vector2(0.12, 0.375), Vector2(0, 0.33)]), 0.003, Blocks.material("pent_rust")), Vector3.ZERO, flag)
		_flags.append(flag)
	_ball = ball(BALL, Vector3.ZERO, "#f4f0e4 r0.35")
	_putter = pivot(Vector3.ZERO)
	rounded(Vector3(0.028, 0.03, 0.11), 0.008, Vector3(0, 0.017, 0), "pent_brass", _putter)
	tube([Vector3(0, 0.03, -0.04), Vector3(0, 0.12, -0.06), Vector3(-0.05, 0.9, -0.22)], 0.006, "chrome", _putter)
	tube([Vector3(-0.036, 0.68, -0.178), Vector3(-0.05, 0.92, -0.224)], 0.013, "leather", _putter)
	_putter.hide()
	var card := QuadMesh.new()
	card.size = Vector2(1, 0.035)
	card.center_offset = Vector3(0.5, 0, 0)
	card.orientation = PlaneMesh.FACE_Y
	var chalk := StandardMaterial3D.new()
	chalk.albedo_color = Color(0.95, 0.75, 0.4, 0.7)
	chalk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	chalk.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	card.material = chalk
	_arrow = part(card, Vector3.ZERO)
	_arrow.hide()
	_place(HOLES[0][0])
	_station = station("Play a round of putting", "", Vector3(0.3, 0.8, 0.3), Vector3(-HALF.x - 0.22, 0.45, 0.4), Vector3(-2.4, 1.4, 0), Vector3.ZERO)
	_station.began.connect(_start)
	_station.finished.connect(func() -> void:
		_putter.hide()
		_arrow.hide())
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion and not _rolling:
			_aim += (event as InputEventMouseMotion).screen_relative.x * 0.0012 * Settings.mouse_sensitivity)


func capture() -> Variant:
	return {"best": best}


func restore(state: Variant) -> void:
	best = int(state.best)


func _on_green(at: Vector2) -> Vector3:
	return Vector3(at.x, LIFT, at.y)


func _start() -> void:
	_strokes = 0
	_next(0)
	fact("terrace_putting")


func _next(hole: int) -> void:
	_hole = hole
	_place(HOLES[hole][0])
	_aim = (CUPS[HOLES[hole][1]] - _at).angle()
	_ready_to_hit()


func _place(at: Vector2) -> void:
	_at = at
	_speed = Vector2.ZERO
	_ball.position = _on_green(at) + Vector3.UP * BALL


func _ready_to_hit() -> void:
	_rolling = false
	_power = 0.0
	_putter.show()
	_arrow.show()
	_describe()


func _describe() -> void:
	var record := "      Best %d" % best if best > 0 else ""
	_station.say_hint("Hole %d of 9      Strokes %d%s      [A] [D]  Aim   [Space]  Hold, then let go" % [_hole + 1, _strokes, record])


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	if _rolling:
		_roll(delta)
	else:
		_aim += _station.stick().x * delta * 0.55
		if _station.is_held():
			_power = move_toward(_power, 1.0, delta * 0.65)
		elif _power > 0.02:
			_hit()
	var way := Vector2.from_angle(_aim)
	if not _rolling:
		_putter.transform = Transform3D(Basis(Vector3.UP, -_aim), _on_green(_at - way * (0.045 + _power * 0.3)) + Vector3.UP * _power * _power * 0.05)
		_arrow.transform = Transform3D(Basis(Vector3.UP, -_aim) * Basis.from_scale(Vector3(0.25 + _power * 1.4, 1, 1)), _on_green(_at + way * 0.06) + Vector3.UP * 0.004)
	for i: int in _flags.size(): # The flag comes out as the ball gets near.
		var out := i == int(HOLES[_hole][1]) and _at.distance_to(CUPS[i]) < 0.6
		_flags[i].position.y = lerpf(_flags[i].position.y, LIFT + (0.5 if out else 0.0), 1.0 - exp(-6.0 * delta))
	var eye := _on_green(_at - way * 0.95) + Vector3.UP * 0.85
	var goal := global_transform * Transform3D(Basis.looking_at(_on_green(_at + way * 0.9) - eye), eye)
	_station.aim(_station.view.global_transform.interpolate_with(goal, 1.0 - exp(-(2.0 if _rolling else 5.0) * delta)))


func _hit() -> void:
	_strokes += 1
	_last = _at
	_speed = Vector2.from_angle(_aim) * lerpf(0.35, 3.6, pow(_power, 1.3))
	_rolling = true
	_arrow.hide()
	sound("penthouse_terrace_putt", _on_green(_at), -12.0 + 9.0 * _power)
	var swing := create_tween()
	swing.tween_property(_putter, "position", _on_green(_at + Vector2.from_angle(_aim) * 0.1) + Vector3.UP * 0.03, 0.09)
	swing.tween_interval(0.35)
	swing.tween_callback(_putter.hide)
	_describe()


func _roll(delta: float) -> void:
	var cup: Vector2 = CUPS[HOLES[_hole][1]]
	var left := delta
	while left > 0.0:
		var step := minf(left, 0.008)
		left -= step
		# The hill pushes outward around its foot, and the deck falls a little south.
		var from_hill := _at - HILL
		var slope := from_hill * 5.0 * exp(-from_hill.length_squared() / 0.16) + Vector2(0, 0.06)
		_speed += slope * step
		_speed = _speed.move_toward(Vector2.ZERO, 0.62 * step)
		_at += _speed * step
		for axis: int in 2:
			var edge := HALF[axis] - BALL - 0.03
			if absf(_at[axis]) > edge:
				_at[axis] = signf(_at[axis]) * edge
				_speed[axis] *= -0.6
				if absf(_speed[axis]) > 0.15:
					sound("penthouse_terrace_putt", _on_green(_at), -20.0, 0.7)
		var from_cup := _at.distance_to(cup)
		if from_cup < CUP and _speed.length() < 1.5:
			_sink(cup)
			return
		if from_cup < CUP: # Too fast: it lips out.
			_speed = _speed.rotated(signf(_speed.cross(cup - _at)) * 0.05)
	_ball.position = _on_green(_at) + Vector3.UP * (BALL + 0.035 * exp(-(_at - HILL).length_squared() / 0.16))
	_ball.rotate(Vector3(_speed.y, 0, -_speed.x).normalized() if _speed.length() > 0.001 else Vector3.RIGHT, _speed.length() * delta / BALL)
	if _speed.length() < 0.012:
		_aim = (cup - _at).angle()
		_ready_to_hit()


func _sink(cup: Vector2) -> void:
	_speed = Vector2.ZERO
	_rolling = false
	_ball.position = _on_green(cup) + Vector3.DOWN * 0.01
	sound("penthouse_terrace_cup", _on_green(cup), -3.0)
	set_process(false)
	await get_tree().create_timer(1.1, false).timeout
	set_process(true)
	if not _station.in_use():
		_place(HOLES[0][0])
		return
	if _hole < HOLES.size() - 1:
		_next(_hole + 1)
		return
	var line := "%d strokes. Par is %d." % [_strokes, PAR]
	if best == 0 or _strokes < best:
		best = _strokes
		line += " Your best card."
	Captions.say(self, line, 5.0)
	_strokes = 0
	_next(0)
