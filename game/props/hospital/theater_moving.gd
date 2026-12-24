extends Prop
## How the theater came here, as a clockwork model. Hold the handle and it comes down
## from its old street brick by brick, and goes up again inside the tower. Every brick
## has its own place, except one.

const OLD := Vector3(-0.56, 0.93, 0.0)
const NEW := Vector3(0.5, 1.40, 0.0)
const COURSES := 9
const SECONDS := 16.0

var part_done := 0.0

var _bricks: MultiMesh
var _from: Array[Transform3D] = []
var _to: Array[Transform3D] = []
var _start: PackedFloat32Array = []
var _way := 1.0
var _crank: Node3D
var _station: PropStation
var _counter: Label3D
var _hum: AudioStreamPlayer3D
var _landed := 0
var _roof: MeshInstance3D


func _ready() -> void:
	remember()
	_bricks = MultiMesh.new()
	_bricks.transform_format = MultiMesh.TRANSFORM_3D
	_bricks.use_colors = true
	var brick := BoxMesh.new()
	brick.size = Vector3(0.036, 0.017, 0.02)
	var clay := StandardMaterial3D.new()
	clay.vertex_color_use_as_albedo = true
	clay.roughness = 0.9
	brick.material = clay
	_bricks.mesh = brick
	_lay()
	_bricks.instance_count = _from.size()
	var dice := RandomNumberGenerator.new()
	dice.seed = 9
	for i: int in _from.size():
		_bricks.set_instance_color(i, Color("9a4a32").lerp(Color("6a3022"), dice.randf()))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _bricks
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.custom_aabb = AABB(Vector3(-0.9, 0.8, -0.35), Vector3(1.8, 1.0, 0.7))
	add_child(node)
	_roof = lathe([Vector2(0.17, 0), Vector2(0.172, 0.006), Vector2(0.12, 0.045), Vector2(0.05, 0.066), Vector2(0, 0.07)] as Array[Vector2], OLD, "#5a7ac8 r0.1 a0.7")
	_crank = pivot(Vector3(0.0, 0.87, 0.345))
	cylinder(0.02, 0.03, Vector3(0, 0, 0.0), "#b58a3e r0.25 m0.9", _crank).rotation.x = PI / 2.0
	rounded(Vector3(0.016, 0.1, 0.008), 0.003, Vector3(0, -0.045, 0.018), "#b58a3e r0.25 m0.9", _crank)
	cylinder(0.011, 0.045, Vector3(0, -0.09, 0.04), "#2a1710 r0.3", _crank).rotation.x = PI / 2.0
	_counter = words("", 0.03, Vector3(0.0, 0.952, 0.303), Color("2a1c08"), "typed")
	_counter.visibility_range_end = 6.0
	_hum = loop("loop_haunted_nursery_clockwork", Vector3(0, 1, 0), -14.0, 8.0)
	_station = station("Turn the handle", "Hold [E]  Turn the handle", Vector3(0.4, 0.36, 0.3), Vector3(0, 0.95, 0.3), Vector3(0.0, 1.66, 1.25), Vector3(0.0, 1.2, 0.0))
	_station.finished.connect(func() -> void:
		_hum.stop()
		set_process(false))
	_station.began.connect(func() -> void: set_process(true))
	set_process(false)
	_place(0.0)


## A horseshoe of brick with a door, laid course by course.
func _lay() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1889
	var top_first: Array[int] = []
	for course: int in COURSES:
		for i: int in 26:
			var turn := TAU * (i + 0.5 * (course % 2)) / 26.0
			if course < 4 and absf(wrapf(turn, -PI, PI)) < 0.3: # The door.
				continue
			if course in [4, 5, 6] and i % 5 == 2: # Windows
				continue
			var at := Vector3(sin(turn) * 0.165, 0.009 + course * 0.0178, cos(turn) * 0.165)
			var brick := Transform3D(Basis(Vector3.UP, turn), at)
			_from.append(brick.translated(OLD))
			_to.append(brick.translated(NEW))
			top_first.append(course)
	var count := _from.size()
	for i: int in count: # The top comes down first, so it would arrive first: it waits in between.
		_start.append(clampf((1.0 - top_first[i] / float(COURSES - 1)) * 0.36 + dice.randf() * 0.05, 0.0, 0.42))


## Where a brick is: standing, flying to its place in the yard, waiting, then going up.
func _brick(i: int, done: float) -> Transform3D:
	var course := roundi((_from[i].origin.y - OLD.y - 0.009) / 0.0178)
	var yard := Transform3D(Basis(Vector3.UP, 0.0), Vector3(-0.14 + (i % 7) * 0.042, 0.94 + (i / 7 % 9) * 0.0185, -0.16 + (i / 63) * 0.045))
	var down := clampf((done - _start[i]) / 0.09, 0.0, 1.0)
	if i == 0: # One brick is left over.
		return _fly(_from[i], Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.06, 0.94, 0.17)), down, 0.2)
	if down < 1.0:
		return _fly(_from[i], yard, down, 0.22)
	var up_at := 0.48 + course / float(COURSES - 1) * 0.36 + (i % 26) / 26.0 * 0.045
	return _fly(yard, _to[i], clampf((done - up_at) / 0.09, 0.0, 1.0), 0.16)


func _fly(a: Transform3D, b: Transform3D, t: float, high: float) -> Transform3D:
	if t <= 0.0:
		return a
	if t >= 1.0:
		return b
	var s := smoothstep(0.0, 1.0, t)
	var made := a.interpolate_with(b, s)
	made.origin.y += sin(s * PI) * high
	made.basis = made.basis * Basis(Vector3.RIGHT, s * TAU)
	return made


func _place(done: float) -> void:
	part_done = done
	var there := 0
	for i: int in _from.size():
		_bricks.set_instance_transform(i, _brick(i, done))
		if done > 0.48 and _brick(i, done).origin.is_equal_approx(_to[i].origin):
			there += 1
	if there != _landed and _station.in_use() and randf() < 0.5:
		sound("hospital_theater_brick", NEW, -16.0, randf_range(0.9, 1.25))
	_landed = there
	_counter.text = "%06d BRICKS" % roundi(there / float(_from.size() - 1) * 212409.0)
	# The glass goes over whole, on its own, last of all.
	var off := smoothstep(0.0, 0.05, done)
	var on_top := smoothstep(0.93, 1.0, done)
	var stand := OLD + Vector3(0, COURSES * 0.0178, 0)
	var wait := Vector3(0.0, 1.32, -0.08)
	var goal := NEW + Vector3(0, COURSES * 0.0178, 0)
	_roof.position = stand.lerp(wait, off).lerp(goal, on_top)


func _process(delta: float) -> void:
	if not _station.is_held():
		if _hum.playing:
			_hum.stop()
		return
	if not _hum.playing:
		_hum.play()
	_crank.rotation.z -= delta * 5.0
	var was := part_done
	_place(clampf(part_done + _way * delta / SECONDS, 0.0, 1.0))
	if was < 1.0 and part_done >= 1.0:
		_way = -1.0
		sound("desk_bell", NEW, -10.0)
		Captions.say(self, "212,409 bricks, each with its number. One left over. Nobody has asked.", 6.0)
		_station.say_hint("Hold [E]  And back again")
	elif was > 0.0 and part_done <= 0.0:
		_way = 1.0
		_station.say_hint("Hold [E]  Turn the handle")


func capture() -> Variant:
	return [part_done, _way]


func restore(state: Variant) -> void:
	if state is Array and (state as Array).size() == 2:
		_way = float(state[1])
		_place(clampf(float(state[0]), 0.0, 1.0))
