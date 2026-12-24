class_name HospitalSurgeryOpLift
extends HospitalSurgeryOp
## Lifting things out through a winding way with a brass rim, without ringing the bell.
## Closing the forceps on a thing takes hold of it. Touching the rim lets it go.

const TIP := 0.0014
const RIM := 0.0014

## Corners of the way in, from outside to its end, and half its width.
var corners: Array[Vector2] = []
var half_width := 0.0085
## What is in there, nearest first: {"id", "at" (0 to 1 along the way), "wanders"}.
var things: Array[Dictionary] = []
## Brass gates that swing across: {"at", "seconds"}.
var gates: Array[Dictionary] = []

var out: Array[String] = []
var carried := -1

var _line := PackedVector2Array()
var _forceps: Node3D
var _prongs: Array[Node3D] = []
var _models: Array[Node3D] = []
var _bars: Array[Node3D] = []
var _along := 0.0
var _cooling := 0.0
var _open := 1.0


func build(done: bool) -> void:
	_line = _smooth(corners)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i: int in _line.size():
		var way := (_line[mini(i + 1, _line.size() - 1)] - _line[maxi(i - 1, 0)]).normalized()
		left.append(_line[i] + way.orthogonal() * half_width)
		right.append(_line[i] - way.orthogonal() * half_width)
	# A pale way to follow, the rim round it, and a round end.
	var ahead := (_line[-1] - _line[-2]).normalized()
	var turned := PackedVector2Array()
	for i: int in range(1, 8):
		turned.append(_line[-1] + ahead.orthogonal().rotated(-PI * i / 8.0) * half_width)
	var rim := PackedVector3Array()
	var floor_paint := Blocks.material("#e4d9bd r0.8")
	var pieces := Node3D.new()
	add_child(pieces)
	for i: int in _line.size() - 1:
		HospitalSurgery.add(pieces, Shapes.prism(PackedVector2Array([left[i], left[i + 1], right[i + 1], right[i]]), 0.002, floor_paint), Vector3(0, 0, 0.004))
	HospitalSurgery.add(pieces, Blocks.cylinder_mesh(Vector3(half_width * 2, 0.002, half_width * 2), "#e4d9bd r0.8"), Vector3(_line[-1].x, _line[-1].y, 0.004), Vector3(PI / 2, 0, 0))
	for point: Vector2 in left:
		rim.append(Vector3(point.x, point.y, 0.02))
	for point: Vector2 in turned:
		rim.append(Vector3(point.x, point.y, 0.02))
	for i: int in right.size():
		var point := right[right.size() - 1 - i]
		rim.append(Vector3(point.x, point.y, 0.02))
	HospitalSurgery.add(pieces, Shapes.tube(rim, RIM, Blocks.material(HospitalSurgery.BRASS), 8))
	for i: int in range(0, rim.size(), 6): # Small posts that hold the rim.
		HospitalSurgery.bar(pieces, [Vector3(rim[i].x, rim[i].y, 0.003), rim[i]], 0.0007, HospitalSurgery.BRASS, 5)
	HospitalSurgery.weld(pieces)
	for i: int in things.size():
		var model := thing(things[i].id)
		add_child(model)
		_models.append(model)
	for gate: Dictionary in gates:
		var bar := Node3D.new()
		var spot := _at(float(gate.at))
		var way := _way(float(gate.at))
		bar.position = Vector3(spot.x, spot.y, 0.02) + Vector3(way.orthogonal().x, way.orthogonal().y, 0) * half_width
		bar.rotation.z = (-way.orthogonal()).angle()
		add_child(bar)
		HospitalSurgery.bar(bar, [Vector3.ZERO, Vector3(half_width * 2.0, 0, 0)], 0.0012, HospitalSurgery.STEEL, 6)
		HospitalSurgery.add(bar, Shapes.sphere(Vector3.ONE * 0.005, Blocks.material(HospitalSurgery.BRASS), 10))
		_bars.append(bar)
	_forceps = Node3D.new()
	add_child(_forceps)
	for side: float in [-1.0, 1.0]:
		var prong := Node3D.new()
		_forceps.add_child(prong)
		_shank(prong, 0.0, 0.0013, HospitalSurgery.STEEL)
		prong.position = Vector3(side * 0.002, side * 0.0012, 0)
		_prongs.append(prong)
	_forceps.hide()
	if done:
		for item: Dictionary in things:
			out.append(item.id)
	_place_things()


func start() -> void:
	super()
	out.clear()
	carried = -1
	_along = 0.0
	hand = _line[0]
	for item: Dictionary in things:
		item["now"] = item.at
	_forceps.show()
	_place_things()


func stop() -> void:
	super()
	carried = -1
	_forceps.hide()


func move(by: Vector2) -> void:
	if _cooling > 0.0:
		return
	var steps := clampi(ceili(by.length() / 0.0008), 1, 60)
	for i: int in steps:
		var next := hand + by / steps
		var nearest := _nearest(next)
		if nearest.y > half_width - RIM - TIP and nearest.x > 0.0001:
			_touch(nearest.x)
			return
		if nearest.x <= 0.0001: # Outside the way in there is room.
			next = next.clamp(_line[0] - Vector2.ONE * 0.012, _line[0] + Vector2.ONE * 0.012)
		var stop_at := _blocked()
		if nearest.x > stop_at: # Something lies in the way. Take it out first.
			next = _at(stop_at)
			nearest.x = stop_at
		hand = next
		_along = nearest.x


func press() -> void:
	if carried >= 0:
		let_go()
		return
	holding = true
	note("hospital_surgery_grip", -14.0)
	for i: int in things.size():
		if things[i].id in out or hand.distance_to(_at(float(things[i].now))) > 0.0075:
			continue
		if things[i].get("wanders", false) and _is_aflutter(i):
			said.emit("It got away. Wait until its wings are shut.")
			note("hospital_surgery_flutter", -14.0, 1.2)
			return
		carried = i
		said.emit("Now back out the way you came.")
		return


func let_go() -> void:
	holding = false
	if carried >= 0:
		things[carried].now = _along
		carried = -1
		note("hospital_surgery_open", -16.0)


func tick(delta: float) -> void:
	_cooling = maxf(_cooling - delta, 0.0)
	_open = move_toward(_open, 0.15 if holding or carried >= 0 else 1.0, delta * 9.0)
	for i: int in 2:
		_prongs[i].position = Vector3(0.0026, 0.0016, 0) * (1.0 if i == 1 else -1.0) * _open
	var shown := hand + (_tremble() if _cooling <= 0.0 else Vector2(sin(_time * 70.0), 0) * 0.0009)
	_forceps.position = Vector3(shown.x, shown.y, 0.014)
	for i: int in gates.size():
		var swing := _gate(i)
		_bars[i].rotation.z = (-_way(float(gates[i].at)).orthogonal()).angle() + swing * 1.75
		if swing < 0.42 and _cooling <= 0.0 and absf(_along - float(gates[i].at)) * _length() < 0.0032:
			_touch(_along - 0.05)
	for i: int in things.size():
		if things[i].get("wanders", false) and i != carried and things[i].id not in out and _is_aflutter(i):
			things[i].now = clampf(float(things[i].at) + sin(_time * 1.3 + i) * 0.05, 0.0, 1.0)
	_place_things()
	if carried >= 0 and _along <= 0.012:
		_take_out()


func solve() -> void:
	for item: Dictionary in things:
		if item.id not in out:
			out.append(item.id)
			body.call(&"to_dish", item.id)
	_place_things()
	_finish()


func words_when_done() -> String:
	return "Out it comes, and not one bell." if touches == 0 else "Out it comes. The bell rang %s." % ("once" if touches == 1 else "%d times" % touches)


## Where the middle of the way is, from 0 at the way in to 1 at its end.
func middle(along: float) -> Vector2:
	return _at(along)


func _take_out() -> void:
	var id := String(things[carried].id)
	out.append(id)
	carried = -1
	holding = false
	body.call(&"to_dish", id)
	_place_things()
	if out.size() == things.size():
		_finish()
	else:
		said.emit("In the dish. There is something else further in.")


func _touch(back_to: float) -> void:
	ring_bell()
	_cooling = 0.45
	if carried >= 0:
		things[carried].now = clampf(_along, 0.0, 1.0)
		carried = -1
	holding = false
	_along = clampf(back_to - 0.02, 0.0, 1.0)
	hand = _at(_along)
	said.emit("The brass. Breathe out, and go on.")


func _blocked() -> float:
	for i: int in things.size():
		if things[i].id not in out and i != carried:
			return minf(float(things[i].now) + 0.004 / _length(), 1.0)
	return 1.0


func _is_aflutter(i: int) -> bool:
	return fmod(_time + i * 1.1, 3.4) < 1.7


## 0 with a gate shut, 1 with it out of the way.
func _gate(i: int) -> float:
	return smoothstep(-0.35, 0.35, sin(_time * TAU / float(gates[i].seconds)))


func _place_things() -> void:
	for i: int in _models.size():
		var item := things[i]
		_models[i].visible = item.id not in out
		var spot := _at(float(item.get("now", item.at)))
		if i == carried:
			spot = Vector2(_forceps.position.x, _forceps.position.y)
		_models[i].position = Vector3(spot.x, spot.y, 0.012 if i == carried else 0.007)
		if item.get("wanders", false):
			var beat := absf(sin(_time * 16.0)) if _is_aflutter(i) or i == carried else 0.12
			HospitalSurgeryButterfly.fold(_models[i], beat)


func _length() -> float:
	var total := 0.0
	for i: int in _line.size() - 1:
		total += _line[i].distance_to(_line[i + 1])
	return total


func _at(along: float) -> Vector2:
	var place := clampf(along, 0.0, 1.0) * (_line.size() - 1)
	var i := mini(floori(place), _line.size() - 2)
	return _line[i].lerp(_line[i + 1], place - i)


func _way(along: float) -> Vector2:
	var i := mini(floori(clampf(along, 0.0, 1.0) * (_line.size() - 1)), _line.size() - 2)
	return (_line[i + 1] - _line[i]).normalized()


## How far along the way a point is, and how far from its middle.
func _nearest(point: Vector2) -> Vector2:
	var best := Vector2(0, INF)
	for i: int in _line.size() - 1:
		var on := Geometry2D.get_closest_point_to_segment(point, _line[i], _line[i + 1])
		var away := on.distance_to(point)
		if away < best.y:
			best = Vector2((i + _line[i].distance_to(on) / maxf(_line[i].distance_to(_line[i + 1]), 0.00001)) / (_line.size() - 1), away)
	return best


## The things found in him, lying in the working plane.
static func thing(id: String) -> Node3D:
	var root := Node3D.new()
	match id:
		"frog": # Tin, green once, with a key in its back.
			HospitalSurgery.add(root, Shapes.sphere(Vector3(0.013, 0.016, 0.009), Blocks.material("#5f8a3a r0.3 m0.3"), 16), Vector3(0, 0, 0.004))
			for side: float in [-1.0, 1.0]:
				HospitalSurgery.add(root, Shapes.sphere(Vector3.ONE * 0.0048, Blocks.material("#e9d36a r0.25"), 10), Vector3(side * 0.0036, 0.0062, 0.0075))
				HospitalSurgery.add(root, Shapes.sphere(Vector3.ONE * 0.0022, Blocks.material("#161514 r0.2"), 8), Vector3(side * 0.0036, 0.0072, 0.0094))
				HospitalSurgery.bar(root, [Vector3(side * 0.004, -0.004, 0.003), Vector3(side * 0.0088, -0.002, 0.003), Vector3(side * 0.006, -0.0085, 0.002), Vector3(side * 0.0095, -0.0095, 0.001)], 0.0013, "#4c7430 r0.35 m0.3", 6)
			HospitalSurgery.bar(root, [Vector3(0, -0.002, 0.008), Vector3(0, -0.002, 0.0115)], 0.0006, HospitalSurgery.STEEL, 5)
			HospitalSurgery.add(root, Blocks.box_mesh(Vector3(0.006, 0.003, 0.0006), HospitalSurgery.STEEL), Vector3(0, -0.002, 0.0118))
		"spoon":
			HospitalSurgery.bar(root, [Vector3(-0.012, 0, 0.002), Vector3(0.011, 0, 0.003)], 0.0009, HospitalSurgery.STEEL, 6)
			HospitalSurgery.add(root, Shapes.sphere(Vector3(0.011, 0.0078, 0.0034), Blocks.material(HospitalSurgery.STEEL), 16), Vector3(-0.0155, 0, 0.002))
			HospitalSurgery.add(root, Shapes.sphere(Vector3(0.0044, 0.0044, 0.002), Blocks.material(HospitalSurgery.COBALT), 10), Vector3(0.0118, 0, 0.003))
		"key":
			HospitalSurgery.bar(root, HospitalSurgery.hoop(0.0036, 14), 0.0009, HospitalSurgery.BRASS, 6)
			HospitalSurgery.bar(root, [Vector3(0.0036, 0, 0), Vector3(0.0165, 0, 0)], 0.0009, HospitalSurgery.BRASS, 6)
			for spot: float in [0.0125, 0.0152]:
				HospitalSurgery.add(root, Blocks.box_mesh(Vector3(0.0016, 0.0036, 0.0011), HospitalSurgery.BRASS), Vector3(spot, -0.0022, 0))
		"moth":
			return HospitalSurgeryButterfly.model("#b7a27c r0.9", "#6d5a3c r0.95", 0.011)
		"butterfly":
			return HospitalSurgeryButterfly.model("#2c52c8 r0.4", "#e2a22a r0.5", 0.013)
	HospitalSurgery.weld(root)
	return root
