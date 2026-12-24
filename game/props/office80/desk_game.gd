extends Prop
## STEADY, a tilting maze. Brandt kept it for conference calls.

const BEST := "office80.maze.best"
const LEVEL := 0.088
const LEAN := 0.105

var maze: Office80Maze

var _station: PropStation
var _board: Node3D
var _ball: MeshInstance3D
var _knobs: Array[Node3D] = []
var _clock := 0.0
var _started := false
var _sinking := 0.0
var _mouse := Vector2.ZERO
var _rolling: AudioStreamPlayer3D
var _plate: Label3D


func _ready() -> void:
	var plan := Building.read_json("res://data/office80/maze.json")
	maze = Office80Maze.new(plan)
	var size := Vector2(plan.size[0], plan.size[1])
	_board = pivot(Vector3(0, LEVEL, 0))
	_make_board(size)
	_ball = ball(Office80Maze.BALL, Vector3.ZERO, "#d0d4d8 r0.08 m1", _board)
	for side: int in 2:
		var knob := pivot(Vector3(size.x / 2.0 + 0.042, 0.05, 0.03) if side == 1 else Vector3(0.05, 0.05, size.y / 2.0 + 0.042))
		var shape := lathe([Vector2(0, 0), Vector2(0.006, 0), Vector2(0.006, 0.008), Vector2(0.021, 0.01), Vector2(0.022, 0.022), Vector2(0.018, 0.027), Vector2(0, 0.027)], Vector3.ZERO, "#1c1a18 r0.45", knob)
		shape.basis = Basis(Vector3.BACK, -PI / 2.0) if side == 1 else Basis(Vector3.RIGHT, PI / 2.0)
		for i: int in 12:
			var way := TAU * i / 12.0
			var rib := box(Vector3(0.012, 0.003, 0.003) if side == 1 else Vector3(0.003, 0.003, 0.012), Vector3.ZERO, "#2e2a26 r0.45", knob)
			rib.position = Vector3(0.017, cos(way) * 0.0215, sin(way) * 0.0215) if side == 1 else Vector3(cos(way) * 0.0215, sin(way) * 0.0215, 0.017)
		Office80Brandt.fuse(knob)
		_knobs.append(knob)
	_plate = words("", 0.0088, Vector3(-0.08, 0.037, size.y / 2.0 + 0.0412), Office80Brandt.ENGRAVED, "serif_bold")
	_rolling = loop("loop_office80_steel_roll", Vector3.ZERO, -30.0, 5.0, _ball)
	_station = station("Play Steady", "Tilt with [W] [A] [S] [D] or the mouse     [Q]  Start over", Vector3(0.4, 0.12, 0.34), Vector3(0, 0.06, 0), Vector3(0, 0.46, 0.19), Vector3(0, LEVEL, 0.012))
	_station.field_of_view = 46.0
	_station.began.connect(func() -> void:
		_mouse = Vector2.ZERO
		restart()
		_rolling.play()
		set_process(true))
	_station.finished.connect(func() -> void: _rolling.stop())
	_station.pressed.connect(func(event: InputEvent) -> void:
		var motion := event as InputEventMouseMotion
		if motion != null:
			_mouse = (_mouse + motion.screen_relative * 0.0035 * Settings.mouse_sensitivity).limit_length(1.0)
		elif event.is_action_pressed(&"extra") or maze.won and Office80Brandt.acts(event):
			restart())
	_show_best()
	restart()
	set_process(false)


func _make_board(size: Vector2) -> void:
	Office80Brandt.clad(box(Vector3(size.x, 0.004, size.y), Vector3(0, -0.002, 0), "trim", _board), Blocks.material("#c8a468 r0.55"))
	for wall: Rect2 in maze.walls:
		var middle := wall.get_center()
		Office80Brandt.clad(rounded(Vector3(wall.size.x, 0.009, wall.size.y), 0.0012, Vector3(middle.x, 0.0045, middle.y), "trim", _board), Blocks.material("#6a3c1c r0.5"))
	for hole: Vector2 in maze.holes:
		cylinder(Office80Maze.HOLE + 0.0012, 0.0004, Vector3(hole.x, 0.0001, hole.y), "#7a5228 r0.7", _board)
		cylinder(Office80Maze.HOLE, 0.0004, Vector3(hole.x, 0.0003, hole.y), "#060404 r1", _board)
	for i: int in maze.path.size() - 1: # The line to follow.
		var from := maze.path[i]
		var to := maze.path[i + 1]
		var line := box(Vector3(from.distance_to(to) + 0.0012, 0.0003, 0.0012), Vector3((from.x + to.x) / 2.0, 0.0002, (from.y + to.y) / 2.0), "#1c1410 r0.8", _board)
		line.rotation.y = -(to - from).angle()
	var end := maze.path[maze.path.size() - 1]
	cylinder(0.0105, 0.0003, Vector3(end.x, 0.0003, end.y), "#b5562a r0.7", _board)
	cylinder(0.0075, 0.0003, Vector3(end.x, 0.0005, end.y), "#ece6d4 r0.8", _board)
	Office80Brandt.fuse(_board)
	for mark: Array in [["START", maze.path[0] + Vector2(0, 0.0105)], ["5 PM", end]]:
		var word := words(mark[0], 0.0052, Vector3((mark[1] as Vector2).x, 0.0009, (mark[1] as Vector2).y), Color("1c1410"), "bold", _board)
		word.rotation.x = -PI / 2.0


func _show_best() -> void:
	var best := float(Facts.value(BEST, 0.0))
	_plate.text = "STEADY" if best <= 0.0 else "STEADY    BEST %.1f" % best


func restart() -> void:
	maze.start()
	_clock = 0.0
	_started = false
	_sinking = 0.0
	_mouse = Vector2.ZERO
	_place_ball()


func _place_ball() -> void:
	_ball.position = Vector3(maze.at.x, Office80Maze.BALL - _sinking, maze.at.y)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	var push := _station.stick() if _station.in_use() else Vector2.ZERO
	if push != Vector2.ZERO:
		_mouse = Vector2.ZERO
	var goal := (push + _mouse).limit_length(1.0) * LEAN if _station.in_use() else Vector2.ZERO
	maze.tilt = maze.tilt.lerp(goal, 1.0 - exp(-7.0 * delta))
	_board.rotation = Vector3(maze.tilt.y, 0, -maze.tilt.x)
	_knobs[1].rotation.x = maze.tilt.y * 9.0
	_knobs[0].rotation.z = -maze.tilt.x * 9.0
	if not _station.in_use():
		if maze.tilt.length() < 0.001:
			set_process(false)
		return
	if maze.lost:
		_sinking += delta * 0.12
		_place_ball()
		if _sinking > 0.16 * 0.12 * 60.0 * 0.07 + 0.05:
			restart()
		return
	if maze.won:
		return
	if goal != Vector2.ZERO:
		_started = true
	if _started:
		_clock += delta
	var before := maze.at
	maze.advance(delta)
	_place_ball()
	var moved := Vector3(maze.at.x - before.x, 0, maze.at.y - before.y)
	if moved.length() > 0.00001:
		_ball.basis = Basis(Vector3.UP.cross(moved).normalized(), moved.length() / Office80Maze.BALL) * _ball.basis.orthonormalized()
	_rolling.volume_db = lerpf(-46.0, -16.0, clampf(maze.speed.length() / 0.3, 0.0, 1.0))
	_rolling.pitch_scale = 0.85 + clampf(maze.speed.length(), 0.0, 0.5)
	if maze.knock > 0.02:
		sound("office80_steel_tick", _board.position, lerpf(-30.0, -10.0, clampf(maze.knock / 0.3, 0.0, 1.0)), randf_range(0.95, 1.05))
		maze.knock = 0.0
	if maze.lost:
		_rolling.volume_db = -60.0
		sound("office80_maze_drop", _board.position, -8.0)
		if maze.reached > maze.path.size() * 0.7:
			Captions.say(self, "So close to five o'clock.", 1.6)
	elif maze.won:
		_rolling.volume_db = -60.0
		finish(_clock)


func finish(seconds: float) -> void:
	sound("order_bell", _board.position, -14.0, 1.2)
	var best := float(Facts.value(BEST, 0.0))
	if best <= 0.0 or seconds < best:
		Facts.put(BEST, seconds)
	Captions.say(self, "%.1f seconds. %s" % [seconds, "Nobody saw." if best <= 0.0 else "Your best." if seconds < best else "Your best is %.1f." % best])
	_show_best()
