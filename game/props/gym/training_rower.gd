class_name GymRower
extends Prop
## A rowing machine. Its board shows two boats on a river of bulbs: the player's,
## and Tomi's best of 1974, which never has a bad day.

const METERS := 500.0
const RECORD := "row_500"
const PULL := 3.0 # Meters a second, each second, with the handle coming.
const DRAG := 0.04
const DRIVE_SECONDS := 0.78
const BACK_SECONDS := 1.0
const FORWARD := -0.34 # Where the seat is with the knees bent, and with the legs straight.
const AFT := 0.42
const FACE := Vector3(0, 0.93, -0.88)

var meters := 0.0
var clock := -1.0
var speed := 0.0
var strokes := 0
## 0 with the knees bent, 1 with the legs straight.
var reach := 0.0

var _station: PropStation
var _board: GymBulbs
var _seat: Node3D
var _grip: Node3D
var _chain: MeshInstance3D
var _wheel: Node3D
var _was_held := false
var _spent := false # This pull is over, and the handle must go forward again.
var _done := false
var _tick := 0.0
var _sway := 0.0


func _ready() -> void:
	_seat = pivot(Vector3(0, 0.36, FORWARD))
	var pad := BowlingAssembly.new()
	pad.rounded(Vector3(0.36, 0.05, 0.27), 0.024, Vector3(0, 0.02, 0), "#f2b632 r0.38")
	pad.box(Vector3(0.16, 0.04, 0.2), Vector3(0, -0.022, 0), "#cfd2d6 r0.26 m0.5")
	for z: float in [-0.08, 0.08]:
		pad.cylinder(0.02, 0.12, Vector3(0, -0.045, z), "#1d1f24 r0.6", Vector3(0, 0, 90))
	part(pad.build(), Vector3.ZERO, _seat)
	_grip = pivot(Vector3.ZERO)
	var bar := BowlingAssembly.new()
	bar.tube([Vector3(-0.23, 0, 0.03), Vector3(-0.14, 0, 0), Vector3(0.14, 0, 0), Vector3(0.23, 0, 0.03)] as Array[Vector3], 0.015, "maple", 12)
	bar.box(Vector3(0.03, 0.03, 0.04), Vector3(0, 0, -0.02), "#cfd2d6 r0.26 m0.5")
	part(bar.build(), Vector3.ZERO, _grip)
	_chain = cylinder(0.005, 1.0, Vector3.ZERO, "#cfd2d6 r0.26 m0.5")
	_wheel = pivot(Vector3(0, 0.42, -1.02))
	var fan := BowlingAssembly.new()
	fan.cylinder(0.05, 0.08, Vector3.ZERO, "#1c2b4a r0.5", Vector3(0, 0, 90))
	for i: int in 8:
		var turn := TAU * i / 8.0
		fan.box(Vector3(0.09, 0.15, 0.005), Vector3(0, cos(turn), sin(turn)) * 0.12, "#f2b632 r0.5" if i % 4 == 0 else "#b9bdc2 r0.35 m1", Vector3(rad_to_deg(turn), 0, 0))
	part(fan.build(), Vector3.ZERO, _wheel)
	_board = GymBulbs.new(Vector2i(64, 26), 0.42)
	_board.position = FACE + Vector3(0, 0, 0.0265)
	add_child(_board)
	_station = station("Row", "Hold [Space] to pull, let go to slide back      [R]  Start over      [Esc]  Get off",
			Vector3(0.5, 0.6, 1.0), Vector3(0, 0.5, 0.05), _eye(0.0), _eye(0.0) + Vector3(0, -0.16, -1))
	_station.began.connect(func() -> void:
		restart()
		set_process(true)
		fact("gym_rower"))
	_station.finished.connect(func() -> void:
		_was_held = false
		_spent = true)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventKey and event.is_pressed() and (event as InputEventKey).physical_keycode == KEY_R:
			restart())
	_place()
	_show()
	set_process(false)


func restart() -> void:
	meters = 0.0
	clock = -1.0
	speed = 0.0
	strokes = 0
	_done = false
	_show()


## Where the other boat is by now.
func pace_meters() -> float:
	var mark: float = GymClub.records()[RECORD].mark
	return clampf(maxf(clock, 0.0) / mark, 0.0, 1.0) * METERS


func _process(delta: float) -> void:
	var held := _station.is_held()
	if held and not _was_held and not _spent:
		if clock < 0.0:
			clock = 0.0
		strokes += 1
		sound("gym_training_stroke", _wheel.position, -4.0, randf_range(0.95, 1.05))
	if _was_held and not held or reach >= 1.0 and held and not _spent:
		_spent = held # Nothing more to pull: let go.
		if not held and reach > 0.3:
			sound("gym_training_slide", Vector3(0, 0.3, 0), -16.0)
	if not held:
		_spent = false
	_was_held = held
	var push := 0.0
	if held and reach < 1.0 and not _spent:
		reach = minf(reach + delta / DRIVE_SECONDS, 1.0)
		push = PULL
	elif not held:
		reach = maxf(reach - delta / BACK_SECONDS, 0.0)
	speed = maxf(speed + (push - DRAG * speed * speed - 0.02) * delta, 0.0)
	_wheel.rotation.x = fposmod(_wheel.rotation.x - speed * delta * 5.0, TAU)
	if clock >= 0.0 and not _done:
		clock += delta
		meters += speed * delta
		if meters >= METERS:
			_finish()
	_place()
	if _station.in_use():
		var eye := _eye(smoothstep(0.0, 1.0, reach))
		_sway += delta
		_station.aim(global_transform * Transform3D(Basis.from_euler(Vector3(lerpf(-0.22, -0.1, reach), 0, 0)), eye))
	elif speed <= 0.05 and reach <= 0.0:
		speed = 0.0
		set_process(false)
		return
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.1
		_show()


func _finish() -> void:
	_done = true
	meters = METERS
	var is_best := GymClub.post(self, RECORD, clock)
	sound("gym_training_bell", FACE, -12.0, 1.4)
	var line := "500 meters in %s, %d strokes." % [GymClub.written(RECORD, clock), strokes]
	if clock < float(GymClub.records()[RECORD].mark):
		line += " Tomi will ask for a rematch."
	elif is_best:
		line += " Your best."
	Captions.say(self, line)


func _eye(share: float) -> Vector3:
	return Vector3(0, 1.16, lerpf(FORWARD, AFT, share) + lerpf(-0.12, 0.12, share))


func _place() -> void:
	var share := smoothstep(0.0, 1.0, reach)
	_seat.position.z = lerpf(FORWARD, AFT, share)
	var inside := _station == null or not _station.in_use() and reach <= 0.0
	_grip.position = Vector3(0, 0.62, -0.74) if inside else Vector3(0, lerpf(0.7, 0.8, share), lerpf(-0.72, 0.14, share))
	var from := Vector3(0, 0.6, -0.84)
	var to := _grip.position
	_chain.position = (from + to) / 2.0
	_chain.basis = Basis(Quaternion(Vector3.UP, (to - from).normalized())).scaled_local(Vector3(1, maxf(from.distance_to(to), 0.01), 1))


func _show() -> void:
	_board.clear()
	var water := Color(0.03, 0.09, 0.17)
	for row: int in 2:
		var y := 3 + row * 6
		for x: int in 64:
			if (x + row * 3 + int(meters * 0.6)) % 7 == 0:
				_board.dot(Vector2i(x, y + 3), water)
		var share := (meters if row == 0 else pace_meters()) / METERS
		_boat(roundi(share * 50.0), y, GymBulbs.AMBER if row == 0 else GymBulbs.SKY, row == 0 and reach > 0.05 and _was_held)
	for y: int in range(1, 12, 2): # The post.
		_board.dot(Vector2i(62, y), GymBulbs.RED)
	_board.write("%d M" % roundi(METERS - meters), 17, GymBulbs.AMBER, 0.02)
	_board.write(GymClub.written(RECORD, maxf(clock, 0.0)), 17, GymBulbs.GREEN if _done else GymBulbs.AMBER, 1.0)
	_board.show_now()


## Nine bulbs of boat, one head, two oars.
func _boat(x: int, y: int, color: Color, pulling: bool) -> void:
	for i: int in 9:
		_board.dot(Vector2i(x + i, y + 1), color)
	for i: int in range(1, 8):
		_board.dot(Vector2i(x + i, y + 2), color.darkened(0.45))
	_board.dot(Vector2i(x + 4, y), color)
	_board.dot(Vector2i(x + 4, y - 1), color)
	for i: int in 2:
		_board.dot(Vector2i(x + (2 - i if pulling else 6 + i), y + 2 + i), Color(0.5, 0.45, 0.35))
