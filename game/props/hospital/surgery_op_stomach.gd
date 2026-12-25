class_name HospitalSurgeryOpStomach
extends HospitalSurgeryOpLift
## The stomach: a teaspoon and a butterfly to lift out, and then the canvas bag they
## were in to tie up again. The cord goes through eight eyelets in turn, and draws the
## bag shut if it is pulled gently.

const EYELETS := 8
const WIDE := Vector2(0.085, 0.052)
const GENTLE := 0.075 # Meters a second.

var tying := false
var threaded := 0
var closed := 0.0

var _bag: Node3D
var _cloth: MeshInstance3D
var _rings: Array[Node3D] = []
var _cord: MeshInstance3D
var _loose_end: MeshInstance3D
var _bow: Node3D
var _bodkin: Node3D
var _pull := 0.0
var _slipping := 0.0


func build(done: bool) -> void:
	super(done)
	_bag = Node3D.new()
	_bag.position.z = 0.012 # Clear of the walls of the maze.
	add_child(_bag)
	_cloth = HospitalSurgery.add(_bag, null)
	for i: int in EYELETS:
		var ring := Node3D.new()
		_bag.add_child(ring)
		HospitalSurgery.bar(ring, HospitalSurgery.hoop(0.0048, 16), 0.0013, HospitalSurgery.BRASS, 6)
		_rings.append(ring)
	_cord = HospitalSurgery.add(_bag, null)
	_loose_end = HospitalSurgery.add(_bag, null)
	_bow = Node3D.new()
	_bag.add_child(_bow)
	for side: float in [-1.0, 1.0]:
		HospitalSurgery.bar(_bow, [Vector3(0, 0, 0), Vector3(side * 0.012, 0.009, 0.004), Vector3(side * 0.024, 0.007, 0.004), Vector3(side * 0.023, -0.001, 0.004), Vector3(side * 0.011, -0.002, 0.004), Vector3(0, 0, 0.001)], 0.0016, HospitalSurgery.COBALT_CLOTH, 6)
		HospitalSurgery.bar(_bow, [Vector3(0, 0, 0.001), Vector3(side * 0.007, -0.012, 0.004), Vector3(side * 0.013, -0.027, 0.003)], 0.0015, HospitalSurgery.COBALT_CLOTH, 6)
	HospitalSurgery.add(_bow, Shapes.sphere(Vector3.ONE * 0.007, Blocks.material(HospitalSurgery.COBALT_CLOTH), 10), Vector3(0, 0, 0.003))
	HospitalSurgery.weld(_bow)
	_bodkin = Node3D.new() # Blunt, with an eye for the cord.
	_bag.add_child(_bodkin)
	HospitalSurgery.bar(_bodkin, [Vector3(0, 0, 0), Vector3(0.012, -0.02, 0.012)], 0.0016, HospitalSurgery.STEEL, 8)
	HospitalSurgery.bar(_bodkin, [Vector3(0.012, -0.02, 0.012), Vector3(0.05, -0.085, 0.05)], 0.0036, HospitalSurgery.WOOD, 10)
	tying = done
	threaded = EYELETS if done else 0
	closed = 1.0 if done else 0.0
	_draw()


func start() -> void:
	super()
	tying = false
	threaded = 0
	closed = 0.0
	_draw()


func stop() -> void:
	super()
	_bodkin.hide()


func solve() -> void:
	for item: Dictionary in things:
		if item.id not in out:
			body.call(&"to_dish", item.id)
			out.append(item.id)
	tying = true
	threaded = EYELETS
	closed = 1.0
	_draw()
	_finish()


func words_when_done() -> String:
	return "The bag is closed and tied."


func move(by: Vector2) -> void:
	if not tying:
		super(by)
		return
	if threaded < EYELETS:
		hand = (hand + by).clamp(-size / 2.0, size / 2.0)
		if hand.distance_to(_eyelet(threaded)) < 0.0065:
			threaded += 1
			note("hospital_surgery_string", -14.0, 0.9 + threaded * 0.05)
			if threaded == EYELETS:
				hand = _eyelet(EYELETS - 1)
				said.emit("Now pull the cord down slowly.")
	else:
		_pull += maxf(-by.y, 0.0)


func press() -> void:
	if not tying:
		super()


func tick(delta: float) -> void:
	if not tying:
		super(delta)
		return
	_forceps.hide()
	if threaded == EYELETS and not is_done:
		var speed := _pull / maxf(delta, 0.0001)
		_pull = 0.0
		_slipping = maxf(_slipping - delta, 0.0)
		if speed > GENTLE * 4.0 and _slipping <= 0.0 and closed > 0.1:
			_slipping = 0.6
			closed = maxf(closed - 0.15, 0.0)
			touches += 1
			note("hospital_surgery_string", -8.0, 0.7)
			said.emit("The cord slipped. Pull more slowly.")
		elif speed > 0.0 and _slipping <= 0.0:
			closed = minf(closed + minf(speed, GENTLE) * delta * 7.0, 1.0)
		if closed >= 1.0:
			note("hospital_surgery_stitch", -8.0)
			_draw()
			_finish()
			return
	_draw()


func _finish() -> void:
	if not tying and not out.is_empty():
		tying = true
		_forceps.hide()
		hand = Vector2(0, 0)
		said.emit("Now thread the cord through each eyelet in turn.")
		_draw()
		return
	super()


func _eyelet(i: int) -> Vector2:
	var angle := deg_to_rad(-62.0) - TAU * i / EYELETS
	return Vector2(cos(angle) * WIDE.x, sin(angle) * WIDE.y) * lerpf(1.0, 0.13, closed)


func _draw() -> void:
	_bag.visible = tying
	if not tying:
		return
	var rim := PackedVector3Array()
	var normals := PackedVector3Array()
	for i: int in 48:
		var ring: Array[Vector3] = []
		for step: int in 2:
			var angle := TAU * (i + step) / 48.0
			var way := Vector2(cos(angle), sin(angle))
			var pleat := (0.0022 if (i + step) % 2 == 0 else -0.0016) * closed
			var inside := Vector2(way.x * WIDE.x, way.y * WIDE.y) * lerpf(0.86, 0.05, closed)
			ring.append(Vector3(way.x * size.x * 0.5, way.y * size.y * 0.5, 0.012 + pleat * 0.6))
			ring.append(Vector3(inside.x, inside.y, 0.024 + pleat + closed * 0.004))
		for corner: int in [0, 1, 3, 0, 3, 2]:
			rim.append(ring[corner])
		var face := (ring[3] - ring[0]).cross(ring[1] - ring[0]).normalized()
		face = face if face.z > 0.0 else -face
		for corner: int in 6:
			normals.append(face)
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = rim
	surface[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	mesh.surface_set_material(0, _canvas())
	_cloth.mesh = mesh
	var path := PackedVector3Array()
	for i: int in EYELETS:
		var at := _eyelet(i)
		_rings[i].position = Vector3(at.x, at.y, 0.0265 + closed * 0.003)
		_rings[i].scale = Vector3.ONE * lerpf(1.0, 0.62, closed)
		if i < threaded:
			path.append(Vector3(at.x, at.y, 0.029 if i % 2 == 0 else 0.026))
			if i < threaded - 1:
				var half := (at + _eyelet(i + 1)) * 0.5
				path.append(Vector3(half.x, half.y, 0.031 if i % 2 == 0 else 0.027))
	_cord.visible = path.size() > 1
	if path.size() > 1:
		_cord.mesh = Shapes._mesh(Shapes._tube(path, 0.0014, 6), Blocks.material(HospitalSurgery.COBALT_CLOTH))
	_bow.visible = closed >= 1.0
	_bow.position = Vector3(0, 0, 0.036)
	_bodkin.visible = not is_done and closed < 1.0
	var tip := hand + _tremble()
	if threaded == EYELETS:
		tip = _eyelet(EYELETS - 1) + Vector2(0.0, -0.05 * closed)
	_bodkin.position = Vector3(tip.x, tip.y, 0.03)
	_loose_end.visible = _bodkin.visible and threaded > 0
	if _loose_end.visible:
		var from := _eyelet(threaded - 1)
		_loose_end.mesh = Shapes._mesh(Shapes._tube(PackedVector3Array([Vector3(from.x, from.y, 0.029), Vector3(tip.x + 0.0001, tip.y, 0.03)]), 0.0014, 6), Blocks.material(HospitalSurgery.COBALT_CLOTH))
	for i: int in EYELETS: # The next one shines.
		(_rings[i].get_child(0) as MeshInstance3D).mesh = Shapes.tube(PackedVector3Array(HospitalSurgery.hoop(0.0048, 16)), 0.0013, Blocks.material("#ffd98a r0.3 g1.6" if i == threaded else HospitalSurgery.BRASS), 6)


static func _canvas() -> Material:
	var made := Blocks.material(HospitalSurgery.CANVAS).duplicate() as StandardMaterial3D
	made.cull_mode = BaseMaterial3D.CULL_DISABLED
	return made
