extends Prop
## An old bonsai on a turntable, with snips to shape it. Clipped leaves stay
## where they fall, and the tree grows back as the greenhouse's clock goes on.

@export var seed_number := 1
## "pine", "windswept", "cascade" or "maple".
@export var style := "pine"

const TOP := 0.78
const SLAB := 0.022
const SLAB_RADIUS := 0.245
## Growth for each unit of the greenhouse's clock.
const RATE := 0.11
const CUT_REACH := 0.033
const MOST_LITTER := 240
const FIELD := 42.0

## How grown each tuft is, from 0 to 1.
var growth := PackedFloat32Array()
var fallen := 0

var _tree: BonsaiTree
var _table: Node3D
var _leaves: MultiMesh
var _blooms: MultiMesh
## Which place of which mesh shows a tuft.
var _slots: Array[Vector2i] = []
var _litter: MultiMesh
var _rests: Array[Transform3D] = []
var _falling: Array[Dictionary] = []
var _station: PropStation
var _snips: Node3D
var _blades: Array[Node3D] = []
var _open := 1.0
var _soil := 0.0
var _turn := 0.0
var _spin := 0.0
var _rise := 14.0
var _mouse := Vector2(-1, -1)
var _aimed := -1


func _ready() -> void:
	remember()
	_tree = BonsaiTree.new(style, seed_number)
	style = _tree.style
	_table = pivot(Vector3(0, TOP, 0))
	_make_pot()
	part(_tree.wood, Vector3(0, _soil, 0), _table)
	_make_leaves()
	growth.resize(_tree.tufts.size())
	growth.fill(1.0)
	_show_leaves()
	_make_snips()
	_make_plate()
	_station = station("Clip the bonsai", "[Mouse]  Clip     [A] [D]  Turn     [W] [S]  Look higher or lower     [Q]  Sweep up",
			Vector3(0.62, 0.62, 0.52), Vector3(0, TOP + 0.34, 0), Vector3(0, 1.3, 1.05), Vector3(0, 1.05, 0))
	_station.field_of_view = FIELD
	_station.wants_mouse = true
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_on_pressed)
	set_process(false)


func capture() -> Dictionary:
	var grown := PackedByteArray()
	for amount: float in growth:
		grown.append(roundi(amount * 200.0))
	var lying: Array[int] = [] # Millimeters, then degrees.
	for rest: Transform3D in _rests:
		lying.append_array([roundi(rest.origin.x * 1000.0), roundi(rest.origin.y * 1000.0), roundi(rest.origin.z * 1000.0), roundi(rad_to_deg(rest.basis.get_euler().y))])
	return {"growth": Marshalls.raw_to_base64(grown), "clock": Garden.of(self).clock(), "litter": lying, "turn": rad_to_deg(_turn)}


func restore(state: Dictionary) -> void:
	var grown := Marshalls.base64_to_raw(String(state.get("growth", "")))
	if grown.size() == growth.size():
		for i: int in grown.size():
			growth[i] = grown[i] / 200.0
		grow(Garden.of(self).clock() - float(state.get("clock", 0.0)))
	_rests.clear()
	var lying: Array = state.get("litter", [])
	for i: int in range(0, lying.size() - 3, 4):
		_rests.append(Transform3D(Basis(Vector3.UP, deg_to_rad(float(lying[i + 3]))), Vector3(lying[i], lying[i + 1], lying[i + 2]) / 1000.0))
	_turn = deg_to_rad(float(state.get("turn", 0.0)))
	_table.rotation.y = _turn
	_show_litter()
	_show_leaves()


## Lets every clipped tuft grow back by some time of the clock.
func grow(time: float) -> void:
	for i: int in growth.size():
		growth[i] = minf(growth[i] + maxf(time, 0.0) * RATE * (0.75 + 0.5 * fposmod(i * 0.618, 1.0)), 1.0)
	_show_leaves()


## Clips the tufts around one. A full tuft is shortened first, then taken off.
func clip(middle: int) -> int:
	var cut := 0
	for i: int in growth.size():
		if growth[i] > 0.05 and _tree.tufts[i].origin.distance_to(_tree.tufts[middle].origin) < CUT_REACH:
			growth[i] = 0.42 if growth[i] > 0.6 else 0.0
			cut += 1
			for j: int in 2:
				_drop(_tree.tufts[i].origin + Vector3(randf_range(-1, 1), randf_range(-0.5, 1), randf_range(-1, 1)) * 0.012)
	if cut > 0:
		_show_leaves()
	return cut


func sweep() -> void:
	if _rests.is_empty():
		return
	_rests.clear()
	_show_litter()
	sound("greenhouse_study_leaves", Vector3.UP * TOP, -14.0, 0.8)


func _begin() -> void:
	StudyKit.hide_arrow()
	_snips.show()
	_mouse = get_viewport().get_visible_rect().size / 2.0
	set_process(true)


func _end() -> void:
	_snips.hide()


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_mouse = (event as InputEventMouse).position
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire"):
		_open = 0.0
		sound("greenhouse_study_snip", _snips.position, -10.0, randf_range(0.94, 1.08))
		_find()
		if _aimed >= 0 and clip(_aimed) > 0:
			sound("greenhouse_study_leaves", Vector3.UP * TOP, -20.0, randf_range(0.95, 1.15))
	elif event.is_action_pressed(&"extra"):
		sweep()


func _process(delta: float) -> void:
	_fall(delta)
	var turning := 0.0
	if _station.in_use():
		var stick := _station.stick()
		turning = stick.x
		_rise = clampf(_rise - stick.y * delta * 38.0, -8.0, 52.0)
		_mouse += Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down") * delta * 700.0
	_spin = lerpf(_spin, turning * 1.5, 1.0 - exp(-7.0 * delta))
	_turn = wrapf(_turn + _spin * delta, -PI, PI)
	_table.rotation.y = _turn
	if not _station.in_use():
		if _falling.is_empty() and absf(_spin) < 0.001:
			set_process(false)
		return
	var focus := Vector3(0, TOP + _soil + (0.02 if style == "cascade" else 0.2), 0)
	var way := Vector3(0, sin(deg_to_rad(_rise)), cos(deg_to_rad(_rise)))
	var pose := Transform3D(Basis.looking_at(-way), focus + way * 0.98)
	_station.aim(global_transform * pose)
	_find()
	_hold_snips(delta)


## Finds the tuft nearest the middle of the pointer, in front before behind.
func _find() -> void:
	var ray := StudyKit.pointer(_table, _mouse)
	var up := Vector3.UP * _soil
	_aimed = -1
	var best := 9.0
	for i: int in growth.size():
		if growth[i] < 0.05:
			continue
		var to := _tree.tufts[i].origin + up - ray[0]
		var depth := to.dot(ray[1])
		var off := (to - ray[1] * depth).length()
		if off < 0.032 and depth + off * 6.0 < best:
			best = depth + off * 6.0
			_aimed = i


func _hold_snips(delta: float) -> void:
	_open = move_toward(_open, 1.0, delta * 4.5)
	for i: int in 2:
		_blades[i].rotation.z = (0.045 + 0.24 * smoothstep(0.15, 1.0, _open)) * (1.0 if i == 0 else -1.0)
	var ray := StudyKit.pointer(self, _mouse)
	var depth := 0.92
	if _aimed >= 0:
		depth = (_table.transform * (_tree.tufts[_aimed].origin + Vector3.UP * _soil) - ray[0]).dot(ray[1]) - 0.008
	var goal := ray[0] + ray[1] * depth
	var ease_in := 1.0 - exp(-26.0 * delta)
	_snips.position = _snips.position.lerp(goal, ease_in) if _snips.position.distance_to(goal) < 0.5 else goal
	# The points reach away from the player and up to the left.
	var way := (ray[1] * 0.75 + Vector3(-0.34, 0.5, 0)).normalized()
	_snips.basis = Basis.looking_at(way, Vector3(0.25, 0.2, 1)) * Basis(Vector3.RIGHT, -PI / 2.0)


func _drop(from: Vector3) -> void:
	_falling.append({"at": from + Vector3.UP * _soil, "speed": Vector3(randf_range(-0.05, 0.05), randf_range(0.0, 0.12), randf_range(-0.05, 0.05)),
			"turn": randf() * TAU, "beat": randf() * TAU})


## Where a falling leaf comes to rest: the pot's soil or the slab around it.
func _ground(at: Vector3) -> float:
	var size: Vector3 = BonsaiTree.KINDS[style][5]
	var on_soil := absf(at.x) < size.x / 2.0 - 0.012 and absf(at.z) < size.z / 2.0 - 0.012
	if on_soil:
		var part := Vector2(at.x / size.x, at.z / size.z).length() * 2.0
		return _soil + 0.014 * maxf(1.0 - part * part, 0.0) + 0.002
	return SLAB + 0.002


func _fall(delta: float) -> void:
	if _falling.is_empty():
		return
	for i: int in range(_falling.size() - 1, -1, -1):
		var leaf := _falling[i]
		leaf.beat += delta * 7.0
		var speed: Vector3 = leaf.speed
		speed.y = maxf(speed.y - 3.2 * delta, -0.42)
		leaf.speed = speed
		var at: Vector3 = leaf.at + speed * delta + Vector3(cos(leaf.beat), 0, sin(leaf.beat * 0.8)) * 0.05 * delta
		var flat := Vector3(at.x, 0, at.z).limit_length(SLAB_RADIUS - 0.015) # Nothing misses the slab.
		at.x = lerpf(at.x, flat.x, 1.0 - exp(-9.0 * delta))
		at.z = lerpf(at.z, flat.z, 1.0 - exp(-9.0 * delta))
		leaf.at = at
		leaf.turn += delta * 3.0
		var floor_at := _ground(at)
		if speed.y < 0.0 and at.y <= floor_at and at.y > floor_at - 0.03:
			_rests.append(Transform3D(Basis(Vector3.UP, leaf.turn), Vector3(at.x, floor_at, at.z)))
			_falling.remove_at(i)
			while _rests.size() > MOST_LITTER:
				_rests.pop_front()
		elif at.y < floor_at: # Beside a hanging branch: it lands on the slab instead.
			leaf.at = Vector3(flat.x, at.y + 0.5 * delta, flat.z)
			if Vector2(at.x, at.z).length() < SLAB_RADIUS:
				leaf.at.y = SLAB + 0.012
	_show_litter()


func _show_litter() -> void:
	fallen = _rests.size()
	_litter.visible_instance_count = mini(_rests.size() + _falling.size(), _litter.instance_count)
	for i: int in _litter.visible_instance_count:
		if i < _rests.size():
			_litter.set_instance_transform(i, _rests[i])
		else:
			var leaf := _falling[i - _rests.size()]
			_litter.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(sin(leaf.beat) * 0.8, leaf.turn, cos(leaf.beat) * 0.6)), leaf.at))


func _show_leaves() -> void:
	for i: int in growth.size():
		var place := _tree.tufts[i]
		var amount := growth[i]
		place.basis = place.basis.scaled(Vector3.ONE * maxf(amount, 0.0001))
		var mesh := _leaves if _slots[i].x == 0 else _blooms
		mesh.set_instance_transform(_slots[i].y, place)
		# New growth is paler, and every tuft has its own shade.
		var shade := 0.88 + 0.24 * fposmod(i * 0.618, 1.0)
		var young := (1.0 - amount) * 0.5
		mesh.set_instance_color(_slots[i].y, Color(shade * (1.0 + young * 0.8), shade * (1.0 + young), shade, 1.0))


func _make_leaves() -> void:
	var counts := [0, 0]
	for i: int in _tree.tufts.size():
		var kind := 1 if _tree.blooming.has(i) else 0
		_slots.append(Vector2i(kind, counts[kind]))
		counts[kind] += 1
	_leaves = _many(_tree.tuft, counts[0], true, _soil)
	if counts[1] > 0:
		_blooms = _many(_tree.bloom, counts[1], true, _soil)
	_litter = _many(_tree.litter, MOST_LITTER + 60, false, 0.0)
	_litter.visible_instance_count = 0


func _many(mesh: Mesh, count: int, colored: bool, high: float) -> MultiMesh:
	var made := MultiMesh.new()
	made.transform_format = MultiMesh.TRANSFORM_3D
	made.use_colors = colored
	made.mesh = mesh
	made.instance_count = count
	made.custom_aabb = AABB(Vector3(-0.45, -0.4, -0.45), Vector3(0.9, 1.1, 0.9))
	var node := MultiMeshInstance3D.new()
	node.multimesh = made
	node.position.y = high
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_table.add_child(node)
	return made


func _make_pot() -> void:
	var size: Vector3 = BonsaiTree.KINDS[style][5]
	var glaze: String = BonsaiTree.KINDS[style][4]
	lathe([Vector2(0, 0.0), Vector2(SLAB_RADIUS - 0.012, 0.0), Vector2(SLAB_RADIUS, 0.006), Vector2(SLAB_RADIUS, SLAB - 0.004), Vector2(SLAB_RADIUS - 0.004, SLAB), Vector2(0, SLAB)],
			Vector3.ZERO, "#2b2d2c r0.55", _table)
	var foot := 0.012
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			rounded(Vector3(size.x * 0.2, foot + 0.006, size.z * 0.18), 0.004, Vector3(x * size.x * 0.34, SLAB + foot / 2.0, z * size.z * 0.33), glaze, _table)
	var body := size.y - foot - 0.016 # The soil lies on top.
	var middle := SLAB + foot + body / 2.0
	rounded(Vector3(size.x * 0.95, body, size.z * 0.93), 0.016, Vector3(0, middle, 0), glaze, _table)
	# A lip in four pieces, so the soil lies inside it.
	var rim := SLAB + size.y
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(size.x + 0.012, 0.016, 0.016), 0.006, Vector3(0, rim - 0.004, side * size.z / 2.0), glaze, _table)
		rounded(Vector3(0.016, 0.016, size.z + 0.012), 0.006, Vector3(side * size.x / 2.0, rim - 0.004, 0), glaze, _table)
	if size.y < 0.1: # A pressed band along the front.
		rounded(Vector3(size.x * 0.72, 0.004, size.z * 0.95), 0.002, Vector3(0, middle + body * 0.12, 0), glaze, _table)
	_soil = rim - 0.008
	var moss := StudyKit.stone(Vector3(size.x * 0.5, 0.02, size.z * 0.5), seed_number + 4, Color("3b3024"), Color("41592a"), 1.0, 12, 28)
	part(_flat_edge(moss), Vector3(0, _soil - 0.004, 0), _table)
	box(Vector3(size.x - 0.012, 0.004, size.z - 0.012), Vector3(0, _soil - 0.004, 0), "#2a1f18 r0.95", _table)
	if style != "cascade":
		var side := -1.0 if style != "windswept" else 1.0
		part(StudyKit.stone(Vector3(0.026, 0.03, 0.02), seed_number + 9, Color("6d706c"), Color("55702f"), 0.35, 10, 14), Vector3(side * size.x * 0.33, _soil + 0.004, size.z * 0.17), _table)


## Squares a round mound off, so it fills the corners of the pot.
func _flat_edge(mesh: ArrayMesh) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var size: Vector3 = BonsaiTree.KINDS[style][5]
	for i: int in points.size():
		var way := Vector2(points[i].x / size.x, points[i].z / size.z) * 2.0
		var most := maxf(maxf(absf(way.x), absf(way.y)), 0.0001)
		way *= minf(way.length() / most * 0.94, 0.96 / most)
		points[i].x = way.x * size.x / 2.0
		points[i].z = way.y * size.z / 2.0
	arrays[Mesh.ARRAY_VERTEX] = points
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, mesh.surface_get_material(0))
	return made


## Black iron snips with big loops. The points are at the origin, toward +Y.
func _make_snips() -> void:
	_snips = pivot(Vector3(0, 1.2, 0.3))
	const IRON := "#23262a r0.38 m0.7"
	for i: int in 2:
		var side := 1.0 if i == 0 else -1.0
		var half := pivot(Vector3(0, -0.046, 0), _snips)
		_blades.append(half)
		var blade: Array[Vector2] = [Vector2(0.0, 0.046), Vector2(-side * 0.0075, 0.012), Vector2(-side * 0.006, -0.006), Vector2(side * 0.004, -0.006), Vector2(side * 0.0035, 0.014)]
		part(Shapes.prism(PackedVector2Array(blade), 0.0022, Blocks.material("#8d9396 r0.25 m0.85")), Vector3(0, 0, side * 0.0012), half)
		var loop_path: Array[Vector3] = [Vector3(0, -0.003, 0), Vector3(side * 0.0025, -0.014, 0)]
		for j: int in 20: # Round and back to where it left the shank.
			var turn := TAU * j / 19.0
			loop_path.append(Vector3(side * (0.0155 - 0.0125 * cos(turn)), -0.036 - 0.0215 * sin(turn) - 0.003 * cos(turn), 0))
		tube(loop_path, 0.0022, IRON, half)
	var pin := cylinder(0.0042, 0.007, Vector3(0, -0.046, 0), "#b8924a r0.3 m0.9", _snips)
	pin.rotation.x = PI / 2.0
	_snips.hide()


func _make_plate() -> void:
	var plate := pivot(Vector3(0, TOP + 0.017, 0.262))
	plate.rotation.x = deg_to_rad(-52)
	rounded(Vector3(0.21, 0.046, 0.004), 0.0018, Vector3.ZERO, "#b8924a r0.3 m0.75", plate)
	var kind: String = BonsaiTree.KINDS[style][0]
	words(kind.to_upper(), 0.0125, Vector3(0, 0.0085, 0.0026), Color("2a1f12"), "serif_bold", plate)
	words("In training since the year before the building", 0.0082, Vector3(0, -0.0085, 0.0026), Color("2a1f12"), "serif", plate)
	var read := handle("Read the plate", Vector3(0.22, 0.05, 0.05), plate.position + Vector3(0, 0, 0.012), func(_player: Player) -> void:
		Captions.say(self, "%s. In training since the year before the building was begun. It has never been moved." % kind))
	read.name = "Plate"
