class_name MoonRoverCourse
extends Prop
## The rover course: a loop of orange flags, two to a gate, and a clock that starts when the
## rover passes the first. Orange powder on the dust shows the way from gate to gate, and lamps burn on the
## two flags to pass next. The gates come from tools/assets/moon_rover.py.

signal finished(seconds: float, is_best: bool)
signal passed(gate: int)

const DATA := "res://data/moon/moon_rover.json"
const HALF := 3.6 # From the middle of a gate to its flags.
const FORGIVING := 2.4 # And how far outside them still counts.
const TALL := 1.35
const CAREFUL := 1.7 # How fast upward the guide will leave the ground.
const GIVE_UP := 600.0 # Seconds.
const PIECES := 32 ## Of each line, between two gates.
const WIDE := 0.17 # Half of a line.
const ARROWS := 3 ## Between two gates.
const ARROW := Vector2(1.1, 4.2) # Half its width, and its length. Long, because it is seen from low down.

var best := 0.0
var last := 0.0
var laps := 0

var _gates: Array[Vector4] = [] # x, z, and the way through, from the middle.
var _next := 0
var _time := 0.0
var _running := false
var _flags: MultiMesh
var _places: Array[Transform3D] = []
var _lamps: Array[Node3D] = [] # On the next two flags.
var _told := -1 # The missed gate the driver has been told of.
var _around := false # The guide missed a gate.
var _bent: Dictionary[int, Vector4] = {} # A flag that was run over: which way, how far, and how fast.


func _ready() -> void:
	remember()
	for gate: Array in Building.read_json(DATA).gates:
		_gates.append(Vector4(gate[0], gate[1], gate[2], gate[3]))
	_build_flags()
	_build_banner()
	for i: int in 2:
		_lamps.append(ball(0.085, Vector3.ZERO, "#ffd98a r0.4 g5"))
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
	var lines := trail.marks("CourseLines", "res://game/props/moon/rover_line.gdshader", gates * (PIECES * 2 + ARROWS))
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
	lines.visible_instance_count = laid


## Puts the lamps on the flags to pass next.
func _show_next() -> void:
	for i: int in 2:
		_lamps[i].position = _places[_next * 2 + i] * Vector3(0, TALL + 0.07, 0)


func _build_flags() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add(tool, Shapes.tube(PackedVector3Array([Vector3(0, -0.25, 0), Vector3(0, TALL, 0)]), 0.012, null, 6), Color("c9cdca"))
	_add(tool, Shapes.tube(PackedVector3Array([Vector3(0, TALL - 0.02, 0), Vector3(0.46, TALL - 0.02, 0)]), 0.005, null, 4), Color("c9cdca"))
	# Nothing blows here, so a wire holds the cloth out, with the creases it was packed in.
	var cloth := [Vector2(0.0, 0.0), Vector2(0.15, 0.012), Vector2(0.30, -0.010), Vector2(0.45, 0.006)]
	tool.set_color(Color("e2611f"))
	for i: int in 3:
		var a: Vector2 = cloth[i]
		var b: Vector2 = cloth[i + 1]
		var low_a := TALL - 0.34 + a.x * 0.12
		var low_b := TALL - 0.34 + b.x * 0.12
		var corners: Array[Vector3] = [Vector3(a.x, TALL - 0.02, a.y), Vector3(b.x, TALL - 0.02, b.y), Vector3(b.x, low_b, b.y), Vector3(a.x, low_a, a.y)]
		for side: float in [1.0, -1.0]:
			var normal := Vector3(-(b.y - a.y), 0, b.x - a.x).normalized() * side
			for k: int in ([0, 1, 2, 0, 2, 3] if side > 0.0 else [0, 2, 1, 0, 3, 2]):
				tool.set_normal(normal)
				tool.add_vertex(corners[k] + normal * 0.002)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.8
	paint.emission_enabled = true # Seen from afar, also in the shade.
	paint.emission = Color("e2611f")
	paint.emission_energy_multiplier = 0.05
	tool.set_material(paint)
	_flags = MultiMesh.new()
	_flags.transform_format = MultiMesh.TRANSFORM_3D
	_flags.mesh = tool.commit()
	_flags.instance_count = _gates.size() * 2
	for i: int in _gates.size() * 2:
		var gate := _gates[i / 2]
		var way := Vector3(gate.z, 0, gate.w)
		var side := Vector3(way.z, 0, -way.x) * (1.0 if i % 2 == 0 else -1.0)
		var at := MoonBase.middle + Vector3(gate.x, 0, gate.y) + side * HALF
		at.y = MoonGround.height(at)
		_places.append(Transform3D(Basis(side, Vector3.UP, side.cross(Vector3.UP)), at - global_position))
		_flags.set_instance_transform(i, _places[i])
	var shown := MultiMeshInstance3D.new()
	shown.name = "Flags"
	shown.multimesh = _flags
	add_child(shown)


func _add(tool: SurfaceTool, mesh: Mesh, color: Color) -> void:
	var arrays := Shapes.arrays_of(mesh)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	tool.set_color(color)
	for i: int in points.size():
		tool.set_normal(normals[i])
		tool.add_vertex(points[i])


## Over the first gate, high enough for the dish.
func _build_banner() -> void:
	var gate := _gates[0]
	var frame := pivot(gate_at(0) - global_position)
	frame.rotation.y = atan2(gate.z, gate.w)
	for side: float in [-1.0, 1.0]:
		var foot := MoonGround.height(frame.to_global(Vector3(side * (HALF + 0.5), 0, 0))) - frame.global_position.y
		cylinder(0.035, 4.4, Vector3(side * (HALF + 0.5), foot + 1.95, 0), "#c4c9ca r0.38 m0.45", frame)
		for back: float in [-1.0, 1.0]:
			tube([Vector3(side * (HALF + 0.5), foot + 2.6, 0), Vector3(side * (HALF + 0.9), foot - 0.05, back * 1.1)], 0.008, "#8b9194 r0.4 m0.5", frame)
	rounded(Vector3(HALF * 2.0 + 0.9, 0.62, 0.02), 0.008, Vector3(0, 3.55, 0), "#dfe2dc r0.8", frame)
	for edge: float in [3.55 + 0.24, 3.55 - 0.24]:
		box(Vector3(HALF * 2.0 + 0.9, 0.09, 0.024), Vector3(0, edge, 0), "#d2571e r0.8", frame)
	for face: float in [0.0, PI]:
		var side := pivot(Vector3(0, 3.55, 0), frame)
		side.rotation.y = face
		words("START AND FINISH", 0.36, Vector3(0, 0, 0.014), Color("14181a"), "sign", side)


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


## Flags are on springs. She bends them and they come back up, waving for some time, as nothing stops them.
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
		_flags.set_instance_transform(i, Transform3D(Basis(axis, bent.z) * _places[i].basis, _places[i].origin))
		if absf(bent.z) < 0.01 and absf(bent.w) < 0.05:
			_flags.set_instance_transform(i, _places[i])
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
