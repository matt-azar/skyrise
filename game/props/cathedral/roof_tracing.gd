class_name CathedralRoofTracing
extends Prop
## The tracing floor: a sheet of plaster on which arches are drawn full size with a compass and cord.
## Set the pin, set the point, walk the point round. Five drawings are begun, and there is room to
## make up more. The arch's foot is toward the player (+Z) and the drawing's up is -Z.

const LIFT := 0.0135
const NEAR := 0.1 ## How close to a pricked mark still counts as on it
const EDGE := Vector2(1.66, 1.32)
const MIDDLE := Vector2(0, 0.52) ## The middle of the sheet, in the drawing's own coordinates
const HALF := 0.6
const HINT := "[Mouse]  Move      [Space] or click  Set the pin, the point, the end      [A] [D]  Another drawing      [Q]  Rub out      [Esc]  Stand up"
const TITLES: Array[String] = ["Round arch", "Pointed arch", "Lancet", "Trefoil", "Four-centered arch", "Your own"]
const ADVICE: Array[String] = ["Pin in the middle of the line. One sweep, foot to foot.", "Pin on one foot, sweep from the other. Then change over.", "The same, with the pins outside the feet.",
		"Three pins, three sweeps, each from cusp to cusp the long way round.", "Four pins. Two small sweeps at the feet, two great ones from far below.", "Every mark is yours."]
const PRAISE: Array[String] = ["Round. Any fool with a cord can make one, he says, and every fool should.", "Pointed. The same cord twice, and it stands higher than it is wide.", "A lancet. Lean, and very pleased with itself.",
		"A trefoil. The same three leaves are in the parapet outside.", "Four centers, flat as a sigh. It came in late and never quite left."]


class Arc:
	var pin: Vector2
	var radius: float
	var from: float
	var sweep: float

	func _init(new_pin: Vector2, new_radius: float, new_from: float, new_sweep: float) -> void:
		pin = new_pin
		radius = new_radius
		from = new_from
		sweep = new_sweep

	func at(share: float) -> Vector2:
		return pin + Vector2.from_angle(from + sweep * share) * radius


var drawing := 0
var solved: Array[int] = []
var arcs: Array[Arc] = []
var cursor := MIDDLE

var _marks: Array[Vector2] = []
var _step := 0
var _pin := Vector2.ZERO
var _start := Vector2.ZERO
var _sweep := 0.0
var _station: PropStation
var _ink: MeshInstance3D
var _live: MeshInstance3D
var _pricks: MeshInstance3D
var _pointer: MeshInstance3D
var _pin_node: MeshInstance3D
var _cord: MeshInstance3D
var _zinc: Array[MeshInstance3D] = []
var _scratch: AudioStreamPlayer3D
var _quiet := 0.0


func _ready() -> void:
	remember()
	_ink = part(null, Vector3.ZERO)
	_live = part(null, Vector3.ZERO)
	_pricks = part(null, Vector3.ZERO)
	var scriber := BowlingAssembly.new()
	scriber.lathe([Vector2(0, 0), Vector2(0.005, 0.03), Vector2(0.006, 0.12), Vector2(0.012, 0.13), Vector2(0.012, 0.2), Vector2(0, 0.205)], Vector3.ZERO, CathedralRoof.STEEL, Vector3.ZERO, 10)
	_pointer = part(scriber.build(), Vector3.ZERO)
	var pin := BowlingAssembly.new()
	pin.lathe([Vector2(0, 0), Vector2(0.004, 0.02), Vector2(0.004, 0.09), Vector2(0.014, 0.095), Vector2(0.014, 0.105), Vector2(0, 0.107)], Vector3.ZERO, CathedralRoof.BRASS, Vector3.ZERO, 10)
	_pin_node = part(pin.build(), Vector3.ZERO)
	_cord = part(CathedralRoof.rope_mesh(0.0035, "#7d1d2a r0.9"), Vector3.ZERO)
	for i: int in 5:
		var zinc := part(_template(i), Vector3(-1.5 + 0.75 * i, 0.30, -1.62)) # Along the board behind the sheet
		zinc.rotation.x = -0.16
		_zinc.append(zinc)
	_scratch = loop("loop_cathedral_roof_scribe", Vector3.ZERO, -14.0, 7.0)
	_station = station("Draw on the tracing floor", HINT, Vector3(2.6, 0.1, 1.2), Vector3(0, 0.05, 0.62), Vector3(0, 2.45, 1.35), Vector3(0, 0, -0.42))
	_station.field_of_view = 66.0
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_pressed)
	set_process(false)
	_choose(0)
	_finish()


func capture() -> Dictionary:
	var kept: Array = []
	for one: Arc in arcs:
		kept.append([one.pin.x, one.pin.y, one.radius, one.from, one.sweep])
	return {"drawing": drawing, "solved": solved, "arcs": kept}


func restore(state: Dictionary) -> void:
	solved.clear()
	for one: Variant in state.get("solved", []) as Array:
		solved.append(int(one))
	_choose(clampi(int(state.get("drawing", 0)), 0, TITLES.size() - 1))
	for one: Array in state.get("arcs", []) as Array:
		arcs.append(Arc.new(Vector2(float(one[0]), float(one[1])), float(one[2]), float(one[3]), float(one[4])))
	_redraw()


## The sweeps that make up a drawing: pin, radius, the angle it starts at and how far it goes.
func plan(which: int) -> Array[Arc]:
	var made: Array[Arc] = []
	match which:
		0:
			made.append(Arc.new(Vector2.ZERO, HALF, 0.0, PI))
		1, 2:
			var out := HALF if which == 1 else 1.0
			var radius := out + HALF
			var top := acos(out / radius)
			made.append(Arc.new(Vector2(-out, 0), radius, 0.0, top))
			made.append(Arc.new(Vector2(out, 0), radius, PI, -top))
		3:
			for i: int in 3:
				var way := PI / 2.0 + TAU / 3.0 * i
				var pin := Vector2(0, 0.52) + Vector2.from_angle(way) * 0.3
				var cusp := Vector2(0, 0.52) + Vector2.from_angle(way - PI / 3.0) * 0.38
				var start := (cusp - pin).angle()
				made.append(Arc.new(pin, cusp.distance_to(pin), start, 2.0 * fposmod(way - start, TAU)))
		4:
			for side: float in [1.0, -1.0]:
				var small := Vector2(side * 0.3, 0)
				var turn := PI / 3.0
				var from := small + Vector2(side * cos(turn), sin(turn)) * 0.3
				var great := from - Vector2(side * cos(turn), sin(turn)) * 1.0
				var top := acos(-side * great.x / 1.0)
				made.append(Arc.new(small, 0.3, 0.0 if side > 0.0 else PI, side * turn))
				made.append(Arc.new(great, 1.0, turn if side > 0.0 else PI - turn, side * (top - turn)))
	return made


func _choose(which: int) -> void:
	drawing = which
	arcs.clear()
	_step = 0
	_marks.assign([Vector2(-HALF, 0), Vector2(HALF, 0), Vector2.ZERO])
	for one: Arc in plan(drawing):
		for at: Vector2 in [one.pin, one.at(0.0), one.at(1.0)]:
			if _nearest(at, 0.01) == Vector2.INF:
				_marks.append(at)
	if drawing == TITLES.size() - 1:
		for x: int in range(-5, 6):
			for y: int in range(-1, 7):
				var at := Vector2(x * 0.3, y * 0.2)
				if _nearest(at, 0.05) == Vector2.INF and absf(at.x) < EDGE.x and absf(at.y - MIDDLE.y) < EDGE.y - 0.1:
					_marks.append(at)
	_redraw()


func _nearest(to: Vector2, within: float) -> Vector2:
	var best := Vector2.INF
	for mark: Vector2 in _marks:
		if mark.distance_to(to) < within and (best == Vector2.INF or mark.distance_to(to) < best.distance_to(to)):
			best = mark
	return best


static func _on_floor(at: Vector2, high := LIFT) -> Vector3:
	return Vector3(at.x, high, -(at.y - MIDDLE.y))


func _begin() -> void:
	set_process(true)
	_pointer.show()
	_advise()


func _advise() -> void:
	Captions.say(self, "%s. %s" % [TITLES[drawing], ADVICE[drawing]], 6.0)


func _finish() -> void:
	set_process(false)
	_step = 0
	for node: MeshInstance3D in [_pointer, _pin_node, _cord, _live]:
		node.hide()
	_scratch.stop()


func _pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		move((event as InputEventMouseMotion).screen_relative * Vector2(1, -1) * 0.0022 * Settings.mouse_sensitivity)
	elif (event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and event.is_pressed()) or (event.is_action_pressed(&"fire") and _station.is_held()):
		set_point()
	elif event.is_action_pressed(&"extra"):
		arcs.clear()
		_step = 0
		sound("cathedral_roof_brush", Vector3.ZERO, -10.0)
		_redraw()
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		_choose(wrapi(drawing + (1 if event.is_action_pressed(&"right") else -1), 0, TITLES.size()))
		sound("cathedral_roof_chalk", Vector3.ZERO, -10.0)
		_advise()


## Where the point is held: on a mark if one is near.
func held_at() -> Vector2:
	var mark := _nearest(cursor, NEAR)
	if _step == 2: # The cord keeps its length.
		var radius := _start.distance_to(_pin)
		if mark == Vector2.INF or absf(mark.distance_to(_pin) - radius) > 0.012:
			return _pin + (cursor - _pin).normalized() * radius
	return mark if mark != Vector2.INF else cursor


func move(by: Vector2) -> void:
	var was := cursor - _pin
	cursor = (cursor + by).clamp(MIDDLE - EDGE, MIDDLE + EDGE)
	if _step == 2 and was.length() > 0.02 and (cursor - _pin).length() > 0.02:
		_sweep = clampf(_sweep + was.angle_to(cursor - _pin), -TAU, TAU)
		_quiet = 0.12


## Puts the pin in, then the point down, then ends the sweep.
func set_point() -> void:
	var at := held_at()
	match _step:
		0:
			_pin = at
			_step = 1
			sound("cathedral_roof_pin", _on_floor(at), -8.0)
		1:
			if at.distance_to(_pin) < 0.05:
				return
			_start = at
			_sweep = 0.0
			cursor = at
			_step = 2
			sound("cathedral_roof_pin", _on_floor(at), -12.0, 1.4)
		2:
			var exact := _swept(at)
			_step = 0
			if absf(exact) > 0.05:
				arcs.append(Arc.new(_pin, _start.distance_to(_pin), (_start - _pin).angle(), exact))
				sound("cathedral_roof_pin", _on_floor(at), -10.0, 1.2)
				_redraw()
				_check()


## The sweep so far, ending exactly where the point is held.
func _swept(at: Vector2) -> float:
	var turned := angle_difference((_start - _pin).angle(), (at - _pin).angle())
	for whole: float in [0.0, TAU, -TAU]:
		if absf(turned + whole - _sweep) < 0.8:
			return turned + whole
	return _sweep


func is_drawn(wanted: Arc) -> bool:
	for one: Arc in arcs:
		if one.pin.distance_to(wanted.pin) < 0.02 and absf(one.radius - wanted.radius) < 0.02:
			var covered := true
			for k: int in 7:
				var angle := wanted.from + wanted.sweep * k / 6.0
				var into := fposmod((angle - one.from) * signf(one.sweep) + 0.06, TAU)
				covered = covered and into <= absf(one.sweep) + 0.12
			if covered:
				return true
	return false


func _check() -> void:
	var wanted := plan(drawing)
	if wanted.is_empty() or drawing in solved:
		return
	for one: Arc in wanted:
		if not is_drawn(one):
			return
	solved.append(drawing)
	sound("cathedral_roof_done", Vector3.ZERO, -6.0)
	Captions.say(self, PRAISE[drawing] + (" That is all five." if solved.size() == 5 else ""), 6.0)
	fact("cathedral_tracing_%d" % drawing)
	_redraw()


func _process(delta: float) -> void:
	move(_station.stick() * Vector2(1, -1) * delta * 0.9 if _step != 0 or _station.stick().y != 0.0 else Vector2.ZERO)
	var at := held_at()
	_pointer.position = _on_floor(at)
	_pointer.rotation = Vector3(0.35, 0, -0.3)
	_pin_node.visible = _step > 0
	_cord.visible = _step > 0 and at.distance_to(_pin) > 0.02
	_pin_node.position = _on_floor(_pin)
	if _cord.visible:
		CathedralRoof.stretch(_cord, _on_floor(_pin, LIFT + 0.03), _on_floor(at, LIFT + 0.03))
	_live.visible = _step == 2
	if _step == 2:
		var one := Arc.new(_pin, _start.distance_to(_pin), (_start - _pin).angle(), _swept(at))
		_live.mesh = _ribbons([one] as Array[Arc], 0.004, "#3a2c20 r0.95")
	_quiet -= delta
	if (_quiet > 0.0 and _step == 2) != _scratch.playing:
		_scratch.playing = _quiet > 0.0 and _step == 2


func _redraw() -> void:
	var done := drawing in solved
	_ink.mesh = _ribbons(arcs, 0.0055 if done else 0.004, "#7d2a1e r0.95" if done else "#3a2c20 r0.95")
	var made := BowlingAssembly.new()
	for mark: Vector2 in _marks:
		made.cylinder(0.011 if absf(mark.y) > 0.001 or mark == Vector2.ZERO else 0.016, 0.0016, _on_floor(mark, 0.0128), "#5a3a2a r0.95", Vector3.ZERO, 10)
	made.box(Vector3(HALF * 2.0, 0.001, 0.003), _on_floor(Vector2.ZERO, 0.0126), "#8a6a5a r0.95")
	_pricks.mesh = made.build()
	for i: int in _zinc.size():
		_zinc[i].visible = i in solved


func _ribbons(list: Array[Arc], wide: float, paint: String) -> Mesh:
	var points := PackedVector3Array()
	for one: Arc in list:
		var steps := maxi(ceili(absf(one.sweep) / 0.09), 2)
		var last_in := Vector3.ZERO
		var last_out := Vector3.ZERO
		for i: int in steps + 1:
			var way := Vector2.from_angle(one.from + one.sweep * i / steps)
			var near := _on_floor(one.pin + way * (one.radius - wide))
			var far := _on_floor(one.pin + way * (one.radius + wide))
			if i > 0:
				points.append_array([last_in, last_out, far, last_in, far, near] if one.sweep < 0.0 else [last_in, far, last_out, last_in, near, far])
			last_in = near
			last_out = far
	if points.is_empty():
		return null
	var normals := PackedVector3Array()
	normals.resize(points.size())
	normals.fill(Vector3.UP)
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	var look := (Blocks.material(paint) as StandardMaterial3D).duplicate() as StandardMaterial3D
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, look)
	return mesh


## The drawing cut out of sheet zinc, about half a meter high.
func _template(which: int) -> Mesh:
	var outline := PackedVector2Array()
	var order: Array[Arc] = plan(which)
	match which:
		1, 2:
			order = [order[0], Arc.new(order[1].pin, order[1].radius, order[1].from + order[1].sweep, -order[1].sweep)]
		4:
			order = [order[0], order[1], Arc.new(order[3].pin, order[3].radius, order[3].from + order[3].sweep, -order[3].sweep), Arc.new(order[2].pin, order[2].radius, order[2].from + order[2].sweep, -order[2].sweep)]
	for one: Arc in order:
		for i: int in 14:
			outline.append(one.at(i / 14.0) * 0.46)
	if which != 3:
		outline.append(order[-1].at(1.0) * 0.46)
		outline.append(Vector2(-HALF * 0.46, -0.1))
		outline.append(Vector2(HALF * 0.46, -0.1))
	return Shapes.prism(outline, 0.004, Blocks.material("cathedral_roof_zinc"))
