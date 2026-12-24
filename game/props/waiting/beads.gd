extends Prop
## Wooden beads on bent wires. Grown people play with it when nobody's looking,
## and here nobody is.

const TOP := 0.45
const PAINTS: Array[String] = ["#b8452e r0.35", "#2f6f6c r0.35", "#d9a441 r0.35", "#33517a r0.35", "#5c7a3c r0.35"]
const RADIUS := 0.023

var beads: Array[Array] = [] # For each wire, how far along its beads are, in meters.
var chosen := 0

var _wires: Array[Curve3D] = []
var _nodes: Array[Array] = []
var _station: PropStation
var _going := 0.0


func _ready() -> void:
	remember()
	var shapes: Array = [
		[Vector3(-0.36, 0, -0.18), Vector3(-0.34, 0.3, -0.16), Vector3(-0.15, 0.42, -0.1), Vector3(0.02, 0.2, -0.14), Vector3(0.2, 0.38, -0.18), Vector3(0.35, 0.28, -0.1), Vector3(0.36, 0, -0.08)],
		[Vector3(-0.33, 0, 0.02), Vector3(-0.32, 0.18, 0.02), Vector3(-0.2, 0.26, 0.1), Vector3(-0.08, 0.16, 0.0), Vector3(0.02, 0.1, -0.06), Vector3(0.1, 0.2, 0.02), Vector3(0.04, 0.32, 0.08), Vector3(-0.04, 0.22, 0.02), Vector3(0.1, 0.12, 0.0), Vector3(0.3, 0.2, 0.06), Vector3(0.32, 0, 0.08)],
		[Vector3(-0.36, 0, 0.2), Vector3(-0.35, 0.12, 0.2), Vector3(-0.22, 0.13, 0.2), Vector3(-0.15, 0.28, 0.18), Vector3(-0.07, 0.13, 0.2), Vector3(0.02, 0.28, 0.18), Vector3(0.1, 0.13, 0.2), Vector3(0.22, 0.3, 0.18), Vector3(0.34, 0.16, 0.2), Vector3(0.35, 0, 0.2)],
	]
	for i: int in shapes.size():
		var curve := Curve3D.new()
		var points: Array = shapes[i]
		for k: int in points.size():
			var lean: Vector3 = (points[mini(k + 1, points.size() - 1)] - points[maxi(k - 1, 0)]) * 0.17
			curve.add_point(points[k] + Vector3(0, TOP, 0), -lean, lean)
		curve.bake_interval = 0.01
		_wires.append(curve)
		var path := PackedVector3Array()
		for d: int in 61:
			path.append(curve.sample_baked(curve.get_baked_length() * d / 60.0))
		part(Shapes.tube(path, 0.0036, Blocks.material(["#b8452e r0.3", "#2f6f6c r0.3", "#d9a441 r0.3"][i]), 7), Vector3.ZERO)
		var row: Array = []
		var nodes: Array = []
		for k: int in [5, 6, 4][i]:
			row.append(RADIUS + k * RADIUS * 2.0)
			var look := (i * 2 + k) % 5
			nodes.append(part(Shapes.sphere(Vector3(1, 0.86, 1) * RADIUS * 1.9, Blocks.material(PAINTS[look]), 14) if k % 3 != 1
					else Blocks.rounded_mesh(Vector3.ONE * RADIUS * 1.6, 0.005, PAINTS[look]), Vector3.ZERO))
		beads.append(row)
		_nodes.append(nodes)
	_station = station("Play with the beads", "[A] [D]  Push the beads      [1]-[3]  Another wire      [Esc]  Get up", Vector3(0.9, 0.5, 0.6), Vector3(0, TOP + 0.22, 0), Vector3(0, TOP + 0.52, 0.78), Vector3(0, TOP + 0.17, 0))
	_station.field_of_view = 48.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		var picked := Captions.picked(event)
		if picked >= 0 and picked < 3:
			chosen = picked
			sound("waiting_bead", _wires[picked].get_point_position(0), -14.0, 1.4))
	_place()


func capture() -> Variant:
	return beads


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), beads.size()):
		if (state[i] as Array).size() == beads[i].size():
			beads[i] = (state[i] as Array).duplicate()
	_place()


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	var push := _station.stick().x
	_going = lerpf(_going, push * 0.5, 1.0 - exp(-8.0 * delta))
	if absf(_going) > 0.004:
		shove(_going * delta)


## Slides the foremost bead that can still move, and whatever lies before it.
func shove(by: float) -> void:
	var row: Array = beads[chosen]
	var long := _wires[chosen].get_baked_length() - RADIUS
	var count := row.size()
	if by > 0.0:
		var pushed := 0
		for k: int in count: # The last one not yet home gets the finger.
			if row[k] < long - (count - 1 - k) * RADIUS * 2.0 - 0.001:
				pushed = k
		row[pushed] = minf(row[pushed] + by, long - (count - 1 - pushed) * RADIUS * 2.0)
		for k: int in range(pushed + 1, count):
			_nudge(row, k, maxf(row[k], row[k - 1] + RADIUS * 2.0))
	else:
		var pushed := count - 1
		for k: int in range(count - 1, -1, -1):
			if row[k] > RADIUS + k * RADIUS * 2.0 + 0.001:
				pushed = k
		row[pushed] = maxf(row[pushed] + by, RADIUS + pushed * RADIUS * 2.0)
		for k: int in range(pushed - 1, -1, -1):
			_nudge(row, k, minf(row[k], row[k + 1] - RADIUS * 2.0))
	for k: int in count:
		var home := RADIUS + k * RADIUS * 2.0
		var far := long - (count - 1 - k) * RADIUS * 2.0
		for stop: float in [home, far]:
			if absf(row[k] - stop) < 0.0005 and absf(by) > 0.0 and not is_equal_approx(row[k], _was(k)):
				sound("waiting_bead", _wires[chosen].sample_baked(row[k]), -12.0, randf_range(0.9, 1.15))
	_place()


var _before: Dictionary[int, float] = {}


func _was(k: int) -> float:
	return _before.get(chosen * 10 + k, -1.0)


func _nudge(row: Array, k: int, to: float) -> void:
	row[k] = to


func _place() -> void:
	for i: int in beads.size():
		for k: int in beads[i].size():
			(_nodes[i][k] as Node3D).position = _wires[i].sample_baked(beads[i][k], true)
			_before[i * 10 + k] = beads[i][k]
