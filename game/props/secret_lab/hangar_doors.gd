class_name LabHangarDoors
extends Prop
## The bay doors, 204 m over the street: four steel leaves that stack against the
## outside of the wall. They follow the news `door_wanted` and tell `door` once they
## have finished. A chain comes up before they move and stays up while they are open.
##
## The prop stands in the middle of the opening and faces the hall.

signal moved

const GROUP := &"lab_hangar_doors"
const WIDE := 11.4
const HIGH := 6.2
const SECONDS := 9.0
const WARNING := 3.2
const POSTS: Array[float] = [-5.45, -3.27, -1.09, 1.09, 3.27, 5.45]

## 0 is shut and 1 is open.
var open := 0.0
var wants_open := false
var is_moving := false
## True while the craft is out, so nobody shuts it out by mistake.
var is_away := false

var _leaves: Array[Node3D] = []
var _gate: Node3D
var _beacons: Array[Node3D] = []
var _domes: Array[MeshInstance3D] = []
var _rumble: AudioStreamPlayer3D
var _wind: AudioStreamPlayer3D
var _city: AudioStreamPlayer3D
var _warning := 0.0
var _speed := 0.0
var _alarm := false


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	# Nobody gets through here, whether the doors are open or shut.
	Blocks.add_shape(self, "Barrier", Vector3(WIDE + 0.4, HIGH, 0.16), Vector3(0, HIGH / 2.0, 0.2))
	for i: int in 4:
		var leaf := pivot(Vector3.ZERO)
		part(_build_leaf(i), Vector3.ZERO, leaf)
		_leaves.append(leaf)
		await FloorManager.breathe(self)
	_build_gate()
	_build_header()
	_rumble = loop("loop_lab_hangar_doors", Vector3(0, 3, 0), -4.0, 45.0)
	_wind = loop("loop_lab_hangar_wind", Vector3(0, 2.5, 0), -12.0, 26.0)
	_city = loop("loop_city_far", Vector3(0, 1, -1), -10.0, 20.0)
	_place()
	FloorManager.when_complete(_begin)


func capture() -> Variant:
	return {"open": wants_open}


func restore(state: Variant) -> void:
	wants_open = bool(state.get("open", false))
	open = 1.0 if wants_open else 0.0
	_place()


static func on(node: Node) -> LabHangarDoors:
	return node.get_tree().get_first_node_in_group(GROUP) as LabHangarDoors


func is_open() -> bool:
	return open >= 1.0 and not is_moving


## Asks for the doors. They warn first, then move.
func want(now: bool) -> void:
	if now == wants_open and not is_moving and _speed == 0.0 and open == (1.0 if now else 0.0):
		_report.call_deferred() # Already so.
		return
	var was_moving := is_moving
	wants_open = now
	is_moving = true
	if not was_moving:
		_warning = WARNING
		sound("lab_hangar_horn", Vector3(-6.2, 5.8, 0.4), 2.0)
		get_tree().create_timer(1.6, false).timeout.connect(func() -> void:
			if is_moving:
				sound("lab_hangar_horn", Vector3(6.2, 5.8, 0.4), 2.0))
	moved.emit()


## Halts them where they are.
func stop() -> void:
	if not is_moving:
		return
	is_moving = false
	_speed = 0.0
	sound("lab_hangar_breaker", Vector3(0, 4, 0), -4.0, 0.8)
	_place()
	moved.emit()


func _begin() -> void:
	var lab := SecretLab.of(self)
	if lab == null:
		return
	lab.news.connect(_on_news)
	if open >= 1.0:
		_report.call_deferred()


func _on_news(what: StringName, about: Dictionary) -> void:
	match what:
		&"door_wanted":
			want(bool(about.get("open", false)))
		&"flight":
			is_away = bool(about.get("away", false))
		&"alarm":
			_alarm = bool(about.get("on", false))
			_light(is_moving or _alarm)


func _report() -> void:
	var lab := SecretLab.of(self) if is_inside_tree() else null
	if lab != null:
		lab.tell(&"door", {"open": wants_open})


func _process(delta: float) -> void:
	if is_moving or _alarm:
		for beacon: Node3D in _beacons:
			beacon.rotate_y(delta * 5.0)
	if not is_moving:
		return
	if _warning > 0.0:
		_warning -= delta
		_gate.position.y = minf(_gate.position.y + delta * 0.5, 0.0) # The chain is up before a gap shows.
		_gate.visible = true
		_light(true)
		return
	if not _rumble.playing:
		_rumble.play()
	var goal := 1.0 if wants_open else 0.0
	var left := absf(goal - open)
	_speed = minf(_speed + delta * 0.03, minf(1.0 / SECONDS, left * 0.55 + 0.006))
	open = move_toward(open, goal, _speed * delta)
	if is_equal_approx(open, goal):
		open = goal
		is_moving = false
		_speed = 0.0
		sound("lab_hangar_door_stop", Vector3(0, 1, 0), 2.0)
		_report()
		moved.emit()
	_place()


func _place() -> void:
	for i: int in 4:
		var side := -1.0 if i < 2 else 1.0
		var is_inner := i % 2 == 1
		_leaves[i].position = Vector3(side * ((1.435 + 5.86 * open) if is_inner else (4.31 + 2.98 * open)), 0, -0.52 if is_inner else -0.3)
	var is_gap := open > 0.0 or is_moving
	if not is_gap and _gate.visible and is_inside_tree() and _gate.position.y > -1.0:
		var down := create_tween()
		down.tween_property(_gate, "position:y", -1.06, 1.6)
		down.tween_callback(func() -> void: _gate.visible = open > 0.0 or is_moving)
	elif is_gap:
		_gate.visible = true
		if not is_moving:
			_gate.position.y = 0.0
	else:
		_gate.visible = false
		_gate.position.y = -1.06
	_wind.playing = open > 0.0
	_city.playing = open > 0.0
	_wind.volume_db = lerpf(-26.0, -7.0, sqrt(open))
	_city.volume_db = lerpf(-30.0, -10.0, sqrt(open))
	if not is_moving:
		_rumble.stop()
	_light(is_moving or _alarm)


func _light(on_now: bool) -> void:
	for dome: MeshInstance3D in _domes:
		dome.material_override = Blocks.material("#ffb347 g2.5" if on_now else "#8a5a1c r0.25")


## One leaf, 2.95 m wide. The two in the middle carry the number and the striped edge.
func _build_leaf(i: int) -> ArrayMesh:
	var made := BowlingAssembly.new()
	var wide := 2.95
	var high := HIGH + 0.18
	var side := -1.0 if i < 2 else 1.0
	var is_inner := i % 2 == 1
	var skin := "#a89f86 r0.55 m0.1"
	var frame := "#8f8874 r0.5 m0.2"
	made.box(Vector3(wide, high, 0.05), Vector3(0, high / 2.0 - 0.04, 0), skin)
	for x: float in [-wide / 2.0 + 0.07, -0.49, 0.49, wide / 2.0 - 0.07]:
		made.box(Vector3(0.12 if absf(x) > 1.0 else 0.07, high, 0.07), Vector3(x, high / 2.0 - 0.04, 0.055), frame)
	for k: int in 6:
		var y := 0.06 + k * (high - 0.2) / 5.0
		made.box(Vector3(wide - 0.02, 0.1, 0.06), Vector3(0, y, 0.052), frame)
		made.box(Vector3(wide - 0.02, 0.014, 0.1), Vector3(0, y + 0.05, 0.06), frame)
		for x: int in 5: # Rivets
			made.cylinder(0.013, 0.01, Vector3(-1.3 + x * 0.65, y, 0.085), LabHangarKit.STEEL, Vector3(90, 0, 0), 6)
	for k: int in 2: # Braces
		var low := 0.1 + k * (high - 0.2) / 5.0 * 2.0
		made.box(Vector3(0.05, 2.7, 0.03), Vector3(side * 0.98, low + 1.3, 0.05), frame, Vector3(0, 0, side * (14 if k == 0 else -14)))
	if is_inner:
		made.box(Vector3(0.14, high - 0.02, 0.012), Vector3(-side * (wide / 2.0 - 0.085), high / 2.0 - 0.04, 0.097), LabHangarKit.HAZARD)
		made.box(Vector3(0.05, high, 0.1), Vector3(-side * (wide / 2.0 + 0.0), high / 2.0 - 0.04, 0.03), LabHangarKit.RUBBER)
		made.text("BAY" if side < 0 else "51", 1.15, Vector3(side * 0.02, 3.13, 0.094), "#3a3934 r0.8", "bold")
	else:
		made.text("CLEAR", 0.24, Vector3(0, 1.55, 0.094), "#3a3934 r0.8", "bold")
		made.text("KEEP", 0.24, Vector3(0, 1.87, 0.094), "#3a3934 r0.8", "bold")
	for x: float in [-1.0, 1.0]: # Wheels
		made.cylinder(0.11, 0.06, Vector3(x, 0.05, 0.05), LabHangarKit.STEEL, Vector3(90, 0, 0), 16)
	# The street sees an ordinary office here, with its blinds down.
	made.box(Vector3(wide - 0.006, high, 0.01), Vector3(0, high / 2.0 - 0.04, -0.031), "#39434a r0.25 m0.4")
	for k: int in 4:
		made.box(Vector3(0.05, high, 0.03), Vector3(-wide / 2.0 + 0.03 + k * 0.963, high / 2.0 - 0.04, -0.045), "#8d9296 r0.4 m0.6")
	for k: int in 3:
		made.box(Vector3(wide, 0.5, 0.02), Vector3(0, 0.2 + k * 2.85, -0.04), "#59636a r0.4 m0.4")
	for k: int in 6:
		if (k * 5 + i) % 4 != 0:
			made.box(Vector3(0.86, 0.6 + (k * 3 + i) % 3 * 0.45, 0.006), Vector3(-0.963 + k % 3 * 0.963, 2.55 + k / 3 * 2.85 - (0.3 + (k * 3 + i) % 3 * 0.225), -0.038), "#cfc6a8 r0.9")
	return made.build()


func _build_gate() -> void:
	_gate = pivot(Vector3(0, -1.06, 0.17))
	var made := BowlingAssembly.new()
	for x: float in POSTS:
		made.cylinder(0.028, 1.02, Vector3(x, 0.51, 0), LabHangarKit.YELLOW, Vector3.ZERO, 12)
		for y: float in [0.3, 0.62]:
			made.cylinder(0.0285, 0.1, Vector3(x, y, 0), LabHangarKit.MAGENTA, Vector3.ZERO, 12)
		made.ball(Vector3.ONE * 0.075, Vector3(x, 1.03, 0), LabHangarKit.YELLOW, Vector3.ZERO, 10)
	for k: int in POSTS.size() - 1:
		for y: float in [0.96, 0.5]:
			for link: int in 16:
				var a := _hang(POSTS[k], POSTS[k + 1], link / 16.0, y)
				var b := _hang(POSTS[k], POSTS[k + 1], (link + 1) / 16.0, y)
				var way := b - a
				made.box(Vector3(way.length() * 1.15, 0.026, 0.009) if link % 2 == 0 else Vector3(way.length() * 1.15, 0.009, 0.026), (a + b) / 2.0, LabHangarKit.YELLOW, Vector3(0, 0, rad_to_deg(atan2(way.y, way.x))))
	made.box(Vector3(0.62, 0.2, 0.008), Vector3(0, 0.74, 0.035), LabHangarKit.YELLOW)
	made.text("KEEP BEHIND CHAIN", 0.055, Vector3(0, 0.74, 0.0395), LabHangarKit.MAGENTA, "sign")
	part(made.build(), Vector3.ZERO, _gate)


func _hang(from: float, to: float, along: float, y: float) -> Vector3:
	return Vector3(lerpf(from, to, along), y - 0.16 * sin(PI * along), 0)


## The drives over the opening, the sill, and the beacons.
func _build_header() -> void:
	var made := BowlingAssembly.new()
	made.box(Vector3(WIDE + 0.3, 0.014, 0.78), Vector3(0, -0.004, -0.26), LabHangarKit.STEEL)
	for z: float in [-0.52, -0.3]:
		made.box(Vector3(WIDE + 0.3, 0.012, 0.05), Vector3(0, 0.004, z), LabHangarKit.DARK)
	for x: float in POSTS:
		made.cylinder(0.05, 0.012, Vector3(x, 0.005, 0.17), LabHangarKit.ALUMINUM, Vector3.ZERO, 14)
	for side: float in [-1.0, 1.0]: # Striped jambs
		made.box(Vector3(0.05, HIGH, 0.32), Vector3(side * (WIDE / 2.0 - 0.02), HIGH / 2.0, 0), "#77766c r0.6")
		made.box(Vector3(0.26, 2.4, 0.014), Vector3(side * (WIDE / 2.0 + 0.15), 1.2, 0.158), LabHangarKit.HAZARD)
	made.box(Vector3(WIDE, 0.05, 0.32), Vector3(0, HIGH - 0.02, 0), "#77766c r0.6")
	part(made.build(), Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 6.2, 5.55, 0.3)
		var stand := BowlingAssembly.new()
		stand.box(Vector3(0.2, 0.05, 0.26), Vector3(0, -0.02, -0.03), LabHangarKit.STEEL)
		stand.cylinder(0.09, 0.05, Vector3(0, 0.03, 0), LabHangarKit.DARK)
		stand.lathe([Vector2(0.05, 0), Vector2(0.06, 0.05), Vector2(0.17, 0.3), Vector2(0.16, 0.3), Vector2(0.04, 0.04), Vector2(0, 0.04)], Vector3(0, -0.24, 0.05), LabHangarKit.SAND, Vector3(90, 0, 0), 18)
		part(stand.build(), at)
		_domes.append(lathe([Vector2(0.075, 0), Vector2(0.075, 0.1), Vector2(0.05, 0.14), Vector2(0, 0.15)], at + Vector3(0, 0.055, 0), "#8a5a1c r0.25"))
		var spinner := pivot(at + Vector3(0, 0.055, 0))
		var shade := BowlingAssembly.new()
		shade.box(Vector3(0.012, 0.13, 0.155), Vector3(0.076, 0.065, 0), LabHangarKit.DARK)
		part(shade.build(), Vector3.ZERO, spinner)
		_beacons.append(spinner)
