class_name LibMapsPantograph
extends Prop
## A pantograph: guide the point around the small island, and the pen at the end
## of the arms draws it twice as large. The table is in tools/floors/lib_maps.py.

const TOP := 0.78
const FIXED := Vector2(-0.4, 0.27) ## The point that never moves, on the table's top.
const ARM := 0.4
const LONGEST := 1500
const HINT := "[Mouse] or [W A S D]  Move the point      [Space]  Pen up, pen down      [Z]  A clean sheet      [Esc]  Leave it"
## Manhattan, roughly, uptown away from the reader. Metres from the fixed point.
const ISLAND: Array[Vector2] = [Vector2(0.155, -0.075), Vector2(0.142, -0.1), Vector2(0.135, -0.135), Vector2(0.137, -0.175), Vector2(0.146, -0.215), Vector2(0.158, -0.25), Vector2(0.169, -0.27), Vector2(0.181, -0.272),
	Vector2(0.184, -0.25), Vector2(0.178, -0.225), Vector2(0.187, -0.2), Vector2(0.196, -0.17), Vector2(0.19, -0.14), Vector2(0.199, -0.112), Vector2(0.184, -0.094), Vector2(0.168, -0.08), Vector2(0.155, -0.075)]

var is_down := true
var line: PackedVector2Array = [] ## What the pen has drawn, from the fixed point. INF lifts it.

var _at := ISLAND[0]
var _station: PropStation
var _bars: Array[Node3D] = []
var _point: Node3D
var _pen: Node3D
var _ink := ImmediateMesh.new()


func _ready() -> void:
	remember()
	var paper := BoxMesh.new()
	paper.size = Vector3(0.62, 0.002, 0.58)
	paper.material = Blocks.material("#e9dfc6 r0.95")
	part(paper, Vector3(0.06, TOP + 0.001, 0))
	var small := ImmediateMesh.new()
	_ribbon(small, PackedVector2Array(ISLAND), 0.0008)
	part(small, _place(Vector2.ZERO, 0.0026)).material_override = Blocks.material("#22355c r0.8")
	part(_ink, _place(Vector2.ZERO, 0.0027)).material_override = Blocks.material("#7a2a1c r0.8")
	words("Manhattan", 0.013, _place(Vector2(0.165, -0.045), 0.0028), Color("22355c"), "hand").rotation.x = -PI / 2.0
	part(Ironwork.spun([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.032, 0.008), Vector2(0.012, 0.014), Vector2(0.008, 0.035), Vector2(0, 0.036)], Ironwork.BRASS), _place(Vector2.ZERO, 0.002))
	for long: float in [ARM, ARM, ARM / 2.0, ARM / 2.0]:
		var bar := pivot(Vector3.ZERO)
		part(Ironwork.join([
			[Ironwork.box(Vector3(long + 0.02, 0.005, 0.014), 0.002, "lib_oak_loose"), Vector3(long / 2.0, 0, 0)],
			[Ironwork.spun([Vector2(0, -0.006), Vector2(0.006, -0.006), Vector2(0.006, 0.006), Vector2(0, 0.007)], Ironwork.BRASS, 12), Vector3.ZERO],
			[Ironwork.spun([Vector2(0, -0.006), Vector2(0.006, -0.006), Vector2(0.006, 0.006), Vector2(0, 0.007)], Ironwork.BRASS, 12), Vector3(long, 0, 0)]]), Vector3.ZERO, bar)
		_bars.append(bar)
	_point = pivot(Vector3.ZERO)
	part(Ironwork.spun([Vector2(0.0004, 0), Vector2(0.003, 0.014), Vector2(0.005, 0.03), Vector2(0.007, 0.05), Vector2(0, 0.054)], Ironwork.BRASS, 12), Vector3.ZERO, _point)
	_pen = pivot(Vector3.ZERO)
	part(Ironwork.spun([Vector2(0.0004, 0), Vector2(0.004, 0.012), Vector2(0.0045, 0.09), Vector2(0, 0.092)], "#7a2a1c r0.5", 12), Vector3.ZERO, _pen)
	_station = station("Use the pantograph", HINT, Vector3(0.92, 0.12, 0.6), Vector3(0, TOP + 0.05, 0), Vector3(0, TOP + 0.72, 0.26), Vector3(0, TOP, -0.02))
	_station.field_of_view = 58.0
	_station.began.connect(func() -> void: set_process(true))
	_station.finished.connect(func() -> void: set_process(false))
	_station.pressed.connect(_press)
	set_process(false)
	_show()


## A point on the paper in the prop's own space.
func _place(at: Vector2, up: float) -> Vector3:
	return Vector3(FIXED.x + at.x, TOP + up, FIXED.y + at.y)


func capture() -> Variant:
	var flat: Array[int] = [] # In tenths of a millimetre. -9999 lifts the pen.
	for at: Vector2 in line:
		flat.append_array([-9999, -9999] if not at.is_finite() else [roundi(at.x * 10000.0), roundi(at.y * 10000.0)])
	return {"line": flat, "down": is_down}


func restore(state: Variant) -> void:
	line.clear()
	for i: int in range(0, (state.line as Array).size(), 2):
		line.append(Vector2.INF if int(state.line[i]) == -9999 else Vector2(state.line[i], state.line[i + 1]) / 10000.0)
	is_down = state.down
	_show()


func _press(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		move((event as InputEventMouseMotion).screen_relative * 0.00022 * Settings.mouse_sensitivity)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		is_down = not is_down
		if not is_down and not line.is_empty() and line[-1].is_finite():
			line.append(Vector2.INF)
		sound("lib_maps_tool", _pen.position, -16.0)
		_show()
	elif event is InputEventKey and event.is_pressed() and (event as InputEventKey).physical_keycode == KEY_Z:
		line.clear()
		sound("lib_maps_paper", _pen.position, -10.0)
		_show()


func _process(delta: float) -> void:
	var way := _station.stick()
	if way != Vector2.ZERO:
		move(way * delta * 0.05)


## Moves the point, and with it the pen, twice as far.
func move(by: Vector2) -> void:
	_at = (_at + by).clamp(Vector2(0.12, -0.285), Vector2(0.235, -0.06))
	if is_down and line.size() < LONGEST and (line.is_empty() or not line[-1].is_finite() or line[-1].distance_to(_at * 2.0) > 0.0016):
		line.append(_at * 2.0)
		if line.size() % 14 == 0:
			sound("lib_maps_pen", _pen.position, -22.0, randf_range(0.9, 1.1))
	_show()


func _show() -> void:
	var end := _at * 2.0
	var high := sqrt(maxf(0.0, ARM * ARM - end.length_squared() / 4.0))
	var elbow := _at + end.normalized().orthogonal() * -high
	_lay(0, Vector2.ZERO, elbow, 0.026)
	_lay(1, elbow, end, 0.032)
	_lay(2, elbow / 2.0, _at, 0.032)
	_lay(3, _at, (elbow + end) / 2.0, 0.026)
	_point.position = _place(_at, 0.003)
	_pen.position = _place(end, 0.003 if is_down else 0.012)
	_ink.clear_surfaces()
	var run: PackedVector2Array = []
	for at: Vector2 in line:
		if at.is_finite():
			run.append(at)
			continue
		_ribbon(_ink, run, 0.0014)
		run.clear()
	_ribbon(_ink, run, 0.0014)


func _lay(which: int, from: Vector2, to: Vector2, up: float) -> void:
	var way := to - from
	_bars[which].transform = Transform3D(Basis(Vector3.UP, -way.angle()), _place(from, up))


func _ribbon(mesh: ImmediateMesh, points: PackedVector2Array, half: float) -> void:
	if points.size() < 2:
		return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in points.size():
		var side := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized().orthogonal() * half
		for way: float in [1.0, -1.0]:
			mesh.surface_set_normal(Vector3.UP)
			mesh.surface_add_vertex(Vector3(points[i].x + side.x * way, 0, points[i].y + side.y * way))
	mesh.surface_end()
