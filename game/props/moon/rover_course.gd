class_name MoonRoverCourse
extends Prop
## The rover course: a loop of orange flags, two to a gate, and a clock that starts when the
## rover passes the first. Orange powder on the dust shows the way from gate to gate, boards with arrows stand
## outside the bends, and the two flags to pass next have lamps and the gate's number. The gates come from tools/assets/moon_rover.py.

signal finished(seconds: float, is_best: bool)
signal passed(gate: int)

const DATA := "res://data/moon/moon_rover.json"
const HALF := 3.6 # From the middle of a gate to its flags.
const FORGIVING := 2.4 # And how far outside them still counts.
const TALL := 2.05
const SIGN := 4.6 # How high the start's sign hangs. As in tools/moon/models/course.py.
const MODEL := "res://art/models/moon_rover/course.glb"
const CAREFUL := 1.7 # How fast upward the guide will leave the ground.
const GIVE_UP := 600.0 # Seconds.
const PIECES := 32 ## Of each line, between two gates.
const WIDE := 0.17 # Half of a line.
const ARROWS := 3 ## Between two gates.
const START := 6 # Pieces of the checkered line across the start.
const BEND := 13.0 # A turn of this many degrees between two gates gets boards with arrows.
const ARROW := Vector2(1.1, 4.2) # Half its width, and its length. Long, because it is seen from low down.

var best := 0.0
var last := 0.0
var laps := 0

var _gates: Array[Vector4] = [] # x, z, and the way through, from the middle.
var _next := 0
var _time := 0.0
var _running := false
var _model: Node
var _flags: MultiMesh
var _places: Array[Transform3D] = [] ## Of the flags, two to a gate, and then of the boards.
var _many: Array[MultiMesh] = [] # Which each of those is drawn by,
var _which: Array[int] = [] # and its number there.
var _lamps: Array[Node3D] = [] # On the next two flags.
var _numbers: Array[Label3D] = []
var _told := -1 # The missed gate the driver has been told of.
var _around := false # The guide missed a gate.
var _bent: Dictionary[int, Vector4] = {} # A flag that was run over: which way, how far, and how fast.


func _ready() -> void:
	remember()
	for gate: Array in Building.read_json(DATA).gates:
		_gates.append(Vector4(gate[0], gate[1], gate[2], gate[3]))
	_model = (load(MODEL) as PackedScene).instantiate()
	_build_flags()
	_build_boards()
	_build_start()
	for i: int in 2:
		var lit := _take("Lamp", self)
		_take("Cage", lit)
		_lamps.append(lit)
		_numbers.append(words("", 0.36, Vector3.ZERO, Color("14181a"), "sign"))
	_model.free()
	_show_next()
	MoonBase.outdoors(self)
	set_physics_process(false)
	FloorManager.when_complete(func() -> void:
		var rover := get_parent().get_node_or_null(^"RoverBuggy") as MoonRover if is_inside_tree() else null
		if rover != null:
			rover.moved_on.connect(_on_moved)
			_lay_lines(get_parent().get_node(^"RoverTrail") as MoonRoverTrail))


## A line through the feet of the flags on each side, and arrows between them.
func _lay_lines(trail: MoonRoverTrail) -> void:
	var gates := _gates.size()
	var lines := trail.marks("CourseLines", "res://game/props/moon/rover_line.gdshader", gates * (PIECES * 2 + ARROWS) + START)
	if lines == null:
		return
	var way: Array[Vector2] = []
	for gate: int in gates:
		for point: Vector3 in _line(gate, PIECES):
			way.append(Vector2(point.x - MoonBase.middle.x, point.z - MoonBase.middle.z))
	var sides: Array[Vector2] = []
	for i: int in way.size():
		var on := (way[(i + 1) % way.size()] - way[i - 1]).normalized()
		sides.append(Vector2(on.y, -on.x))
	var laid := 0
	for i: int in way.size():
		var next := (i + 1) % way.size()
		for hand: float in [-HALF, HALF]:
			MoonRoverTrail.press(lines, laid, way[i] + sides[i] * hand, way[next] + sides[next] * hand, sides[i] * WIDE, sides[next] * WIDE, Color(1, 0, 0))
			laid += 1
	for gate: int in gates:
		for i: int in ARROWS:
			var at := gate * PIECES + PIECES * (2 * i + 1) / (2 * ARROWS)
			var on := Vector2(-sides[at].y, sides[at].x) * ARROW.y / 2.0
			MoonRoverTrail.press(lines, laid, way[at] - on, way[at] + on, sides[at] * ARROW.x, sides[at] * ARROW.x, Color(1, 0, 1))
			laid += 1
	# Checkers across the start.
	var start := Vector2(_gates[0].x, _gates[0].y)
	var onward := Vector2(_gates[0].z, _gates[0].w) * HALF / START
	for i: int in START:
		var at := start + Vector2(onward.y, -onward.x).normalized() * HALF * ((i * 2 + 1.0) / START - 1.0)
		var half := Vector2(onward.y, -onward.x).normalized() * HALF / START
		MoonRoverTrail.press(lines, laid, at - onward, at + onward, half, half, Color(1, 1, 0))
		laid += 1
	lines.visible_instance_count = laid


## Puts the lamps and the number on the flags to pass next.
func _show_next() -> void:
	for i: int in 2:
		var flag := _places[_next * 2 + i]
		_lamps[i].position = flag.origin
		# On the side of the cloth that the driver comes toward.
		var back := -Vector3(_gates[_next].z, 0, _gates[_next].w)
		_numbers[i].position = flag * Vector3(0.46, TALL - 0.30, 0) + back * 0.035
		_numbers[i].rotation.y = atan2(back.x, back.z)
		_numbers[i].text = str(_next + 1)


## A copy of one part of the model.
func _take(id: String, parent: Node3D, at := Vector3.ZERO) -> MeshInstance3D:
	return part((_model.get_node(id) as MeshInstance3D).mesh, at, parent)


func _build_flags() -> void:
	var places: Array[Transform3D] = []
	for i: int in _gates.size() * 2:
		var gate := _gates[i / 2]
		var way := Vector3(gate.z, 0, gate.w)
		var side := Vector3(way.z, 0, -way.x) * (1.0 if i % 2 == 0 else -1.0)
		var at := MoonBase.middle + Vector3(gate.x, 0, gate.y) + side * HALF
		at.y = MoonGround.height(at)
		places.append(Transform3D(Basis(side, Vector3.UP, side.cross(Vector3.UP)), at - global_position))
	_flags = _plant("Flag", places)


## Draws a part of the model at each place, and remembers them for when they are run over.
func _plant(id: String, places: Array[Transform3D]) -> MultiMesh:
	var made := MultiMesh.new()
	made.transform_format = MultiMesh.TRANSFORM_3D
	made.mesh = _thin((_model.get_node(id) as MeshInstance3D).mesh)
	made.instance_count = places.size()
	for i: int in places.size():
		made.set_instance_transform(i, places[i])
		_places.append(places[i])
		_many.append(made)
		_which.append(i)
	var shown := MultiMeshInstance3D.new()
	shown.name = id + "s"
	shown.multimesh = made
	add_child(shown)
	return made


## The same mesh, but the sun shines through it. Half of the course is driven toward the sun, and
## flags and boards would be black there.
static func _thin(mesh: Mesh) -> Mesh:
	var made := mesh.duplicate() as Mesh
	for i: int in made.get_surface_count():
		var look := made.surface_get_material(i) as ShaderMaterial
		if look != null:
			look = look.duplicate() as ShaderMaterial
			look.set_shader_parameter(&"through", 0.7)
			made.surface_set_material(i, look)
	return made


## Boards on the outside of the bends, turned to whoever comes toward them.
func _build_boards() -> void:
	var rocks: Array = Building.read_json("res://data/moon/rocks.json").rocks
	var left: Array[Transform3D] = []
	var right: Array[Transform3D] = []
	for gate: int in _gates.size():
		var turn := rad_to_deg(angle_difference(gate_yaw(gate), gate_yaw(gate + 1)))
		if absf(turn) < BEND:
			continue
		var line := _line(gate) + _line(gate + 1)
		var before := _line(gate - 1) + line
		var out := -signf(turn) # Yaw grows to the left, so the outside of such a bend is on the right.
		for t: float in ([5, 11] if absf(turn) < 35.0 else [3, 8, 13]):
			var on := (line[int(t) + 1] - line[int(t)]).normalized()
			var spot := line[int(t)] + Vector3(on.z, 0, -on.x) * out * (HALF + 1.7)
			for rock: Array in rocks:
				if Vector2(rock[0] + MoonBase.middle.x - spot.x, rock[1] + MoonBase.middle.z - spot.z).length() < float(rock[2]) + 0.8:
					spot += Vector3(on.z, 0, -on.x) * out * (float(rock[2]) + 0.8)
			spot.y = MoonGround.height(spot)
			var from := before[int(t) + 16 - 9] - spot # Some 18 m back.
			from.y = 0.0
			var facing := Transform3D(Basis.looking_at(-from), spot - global_position)
			(left if turn > 0.0 else right).append(facing)
	_plant("Arrow", left)
	_plant("Arrow2", right)


## Over the first gate, high enough for the dish. The ground slopes there, so each mast's foot is placed by itself.
func _build_start() -> void:
	var gate := _gates[0]
	var frame := pivot(gate_at(0) - global_position)
	frame.rotation.y = atan2(gate.z, gate.w)
	var sheet := _take("Arch", frame)
	sheet.mesh = _thin(sheet.mesh)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * (HALF + 0.55), 0, 0)
		_take("Mast", frame, at)
		at.y = MoonGround.height(frame.to_global(at)) - frame.global_position.y
		_take("Foot", frame, at).rotation.y = 0.0 if side > 0.0 else PI
	for face: float in [0.0, PI]:
		var side := pivot(Vector3(0, SIGN, 0), frame)
		side.rotation.y = face
		words("START AND FINISH", 0.46, Vector3(0, 0, 0.022), Color("14181a"), "sign", side)


# The run -----------------------------------------------------------------------------------


func is_running() -> bool:
	return _running


func gate_at(gate: int) -> Vector3:
	var one := _gates[posmod(gate, _gates.size())]
	var at := MoonBase.middle + Vector3(one.x, 0, one.y)
	at.y = MoonGround.height(at)
	return at


func gate_yaw(gate: int) -> float:
	var one := _gates[posmod(gate, _gates.size())]
	return atan2(one.z, one.w)


func gate_count() -> int:
	return _gates.size()


func next_gate() -> Vector3:
	return gate_at(_next)


func clock_now() -> String:
	return clock(_time) if _running else (clock(last) if last > 0.0 else "-")


func clock(seconds: float) -> String:
	return "%d:%04.1f" % [int(seconds / 60.0), fmod(floorf(seconds * 10.0) / 10.0, 60.0)]


func _on_moved(from: Vector3, to: Vector3) -> void:
	if from.distance_to(to) > 2.0:
		return
	_run_over(to, from.distance_to(to))
	if _running and _next != 0 and _crosses(0, from, to): # Back at the start: begin again.
		_start()
		return
	if _running and _next != 0 and _told != _next and _crosses(_next + 1, from, to):
		_told = _next
		Captions.say(self, "You missed gate %d. Its flags have lamps on them." % (_next + 1))
		return
	if not _crosses(_next if _running else 0, from, to):
		return
	if not _running:
		_start()
		return
	if _next == 0:
		_finish()
		return
	_ding("moon_rover_gate", -12.0)
	passed.emit(_next)
	_next = (_next + 1) % _gates.size()
	_show_next()


func _crosses(which: int, from: Vector3, to: Vector3) -> bool:
	var gate := _gates[posmod(which, _gates.size())]
	var middle := MoonBase.middle + Vector3(gate.x, 0, gate.y)
	var way := Vector3(gate.z, 0, gate.w)
	return (from - middle).dot(way) < 0.0 and (to - middle).dot(way) >= 0.0 and absf((to - middle).dot(Vector3(way.z, 0, -way.x))) < HALF + FORGIVING


func _start() -> void:
	_running = true
	_time = 0.0
	_next = 1
	_told = -1
	_show_next()
	_ding("moon_rover_gate", -10.0)
	set_physics_process(true)


func _finish() -> void:
	_running = false
	last = _time
	laps += 1
	var is_best := best <= 0.0 or last < best
	if is_best:
		best = last
	_ding("moon_rover_finish", -8.0)
	Captions.say(self, "Course time %s." % clock(last))
	MoonBase.enter(self, "course")
	finished.emit(last, is_best)


## With the clock running toward a gate.
func begin_at(gate: int) -> void:
	_running = true
	_next = posmod(gate, _gates.size())
	_show_next()
	set_physics_process(true)


func stop() -> void:
	_running = false
	_next = 0
	_show_next()


func _physics_process(delta: float) -> void:
	if _running:
		_time += delta
		var rover := get_parent().get_node(^"RoverBuggy") as MoonRover
		if _time > GIVE_UP or not rover.driven() and not rover.pilot.is_valid():
			stop()
	_straighten(delta)
	if not _running and _bent.is_empty():
		set_physics_process(false)


func _ding(id: String, volume_db: float) -> void:
	var made := AudioStreamPlayer.new()
	made.stream = Sounds.stream(id)
	made.volume_db = volume_db
	made.finished.connect(made.queue_free)
	add_child(made)
	made.play()


## Flags and boards are on springs. She bends them and they come back up, waving for some time, as nothing stops them.
func _run_over(at: Vector3, far: float) -> void:
	if far < 0.005:
		return
	for i: int in _places.size():
		var off := _places[i].origin + global_position - at
		if absf(off.x) < 1.3 and absf(off.z) < 1.3 and Vector2(off.x, off.z).length() < 1.25:
			var way := Vector2(off.x, off.z).normalized()
			_bent[i] = Vector4(way.x, way.y, maxf(_bent[i].z if _bent.has(i) else 0.0, 1.25 - Vector2(off.x, off.z).length() * 0.5), 0.0)
			set_physics_process(true)


func _straighten(delta: float) -> void:
	for i: int in _bent.keys():
		var bent := _bent[i]
		bent.w += (-bent.z * 30.0 - bent.w * 1.1) * delta
		bent.z += bent.w * delta
		var axis := Vector3.UP.cross(Vector3(bent.x, 0, bent.y)).normalized()
		_many[i].set_instance_transform(_which[i], Transform3D(Basis(axis, bent.z) * _places[i].basis, _places[i].origin))
		if absf(bent.z) < 0.01 and absf(bent.w) < 0.05:
			_many[i].set_instance_transform(_which[i], _places[i])
			_bent.erase(i)
		else:
			_bent[i] = bent


## What a fair driver's stick would do for the next flags. For tests and pictures.
func guide(rover: MoonRover) -> Vector2:
	var here := rover.global_position
	var limit := 9.4
	var goal := _next if _running else 0
	var target := gate_at(goal)
	var way := Vector3(sin(gate_yaw(goal)), 0, cos(gate_yaw(goal)))
	if not _running and (here - target).dot(way) > -6.0: # Beside the start: round to the front of it.
		if absf((here - target).dot(Vector3(way.z, 0, -way.x))) > HALF:
			target -= way * 14.0
	elif _running and (_around or (here - target).dot(way) > 1.0) and (here - target).dot(way) > -9.0: # Missed it: round again.
		_around = true
		target -= way * 13.0
	elif _running:
		_around = false
		# Along a smooth line through this gate and the next, some way ahead.
		var line: Array[Vector3] = _line(goal - 1) + _line(goal)
		var nearest := 0
		for i: int in line.size():
			if Vector2(line[i].x - here.x, line[i].z - here.z).length() < Vector2(line[nearest].x - here.x, line[nearest].z - here.z).length():
				nearest = i
		target = line[mini(nearest + 3 + int(maxf(rover.motion.speed, 0.0) * 0.45), line.size() - 1)]
		# Over the rims no faster than she comes down again soon.
		for i: int in range(nearest, mini(nearest + 10, line.size() - 1)):
			var rise := (line[i + 1].y - line[i].y) / maxf(Vector2(line[i + 1].x - line[i].x, line[i + 1].z - line[i].z).length(), 0.1)
			limit = minf(limit, maxf(CAREFUL / maxf(rise, 0.01), 4.5))
	var to := target - here
	var off := wrapf(atan2(to.x, to.z) - atan2(rover.global_basis.z.x, rover.global_basis.z.z), -PI, PI)
	var fast := minf(limit, lerpf(9.4, 4.0, smoothstep(0.3, 0.9, absf(off))))
	return Vector2(clampf(-off * 3.0, -1.0, 1.0), clampf((rover.motion.speed - fast) * 1.5, -1.0, 1.0))


## From one gate to the next. In 16 pieces, each is about two meters.
func _line(gate: int, pieces := 16) -> Array[Vector3]:
	var from := gate_at(gate)
	var to := gate_at(gate + 1)
	var long := from.distance_to(to)
	var leave := Vector3(sin(gate_yaw(gate)), 0, cos(gate_yaw(gate))) * long * 0.33
	var arrive := Vector3(sin(gate_yaw(gate + 1)), 0, cos(gate_yaw(gate + 1))) * long * 0.33
	var made: Array[Vector3] = []
	for i: int in pieces:
		made.append(from.bezier_interpolate(from + leave, to - arrive, to, float(i) / pieces))
	return made


func capture() -> Variant:
	return {"best": best, "last": last, "laps": laps}


func restore(state: Variant) -> void:
	best = float(state.get("best", 0.0))
	last = float(state.get("last", 0.0))
	laps = int(state.get("laps", 0))
