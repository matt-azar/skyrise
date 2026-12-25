class_name MoonSurfaceBase
extends Prop
## What the base looks like from outside: joined cans of white enamel over the plain walls,
## with a dome, tanks, masts and sandbags. The origin is the middle of the floor.
##
## The rooms, walls and ports are laid out in tools/floors/moon_base.py. When they move, change CANS and PORTS.

const WHITE := "#cfd2cc r0.42"
const CREAM := "#bcc4ba r0.5"
const SILVER := "#aeb4b8 r0.34 m0.55"
const DARK := "#26292b r0.8"
const ORANGE := "#d2571e r0.5"
const FOIL := "#c98f2e r0.3 m0.45"

const EAVE := 3.2 # Over the ceilings, where the roofs spring from the walls.
const FOOT := -0.3
const LAND := -0.5
const WALL := 0.16 # From the middle of an outer wall to just outside it.
## How far the skin stands out at each height, for a side.
const BULGE: Array[Vector2] = [Vector2(0.10, FOOT), Vector2(0.26, -0.05), Vector2(0.38, 0.4), Vector2(0.42, 1.0), Vector2(0.42, 1.95), Vector2(0.36, 2.5), Vector2(0.2, 2.95), Vector2(0.06, EAVE)]
const ARCH := 8 # Steps from the eave to the top.
const RIB := 0.05

## x0, z0, x1, z1, which way it lies, height of the top, paint, and which of its sides are
## outside walls: s(outh) n(orth) e(ast) w(est). Ends that aren't only close the vault.
const CANS: Array[Array] = [
	[-18.0, -1.0, -6.0, 7.0, "x", 4.75, WHITE, "sw"],
	[-18.0, -11.0, -6.0, -1.0, "x", 5.1, CREAM, "nw"],
	[-6.0, 1.3, 6.0, 7.0, "x", 4.3, CREAM, "s"],
	[-6.0, -12.0, 6.0, -4.0, "x", 4.7, WHITE, "n"],
	[6.0, -1.0, 18.0, 7.0, "x", 4.75, WHITE, "se"],
	[6.0, -11.0, 12.0, -1.0, "z", 4.4, SILVER, "n"],
	[12.0, -11.0, 18.0, -1.0, "z", 4.3, CREAM, "ne"],
	[-1.7, 7.0, 1.7, 10.4, "z", 3.95, SILVER, "ewh"],
]
## Openings: side, middle along it, sill, width, height. Tunnels are left bare, without a frame.
const PORTS: Array[Array] = [
	["s", -15.0, 0.95, 1.9, 1.0], ["s", -10.0, 0.95, 1.9, 1.0], ["s", -3.8, 1.05, 1.5, 0.9], ["s", 3.8, 1.05, 1.5, 0.9], ["s", 9.0, 0.95, 1.9, 1.0], ["s", 15.0, 0.95, 1.9, 1.0],
	["w", 3.0, 1.2, 0.9, 0.7], ["w", -8.5, 1.2, 0.9, 0.7], ["w", -3.5, 1.2, 0.9, 0.7],
	["n", -3.0, 1.2, 0.9, 0.7], ["n", 0.0, 1.2, 0.9, 0.7], ["n", 3.0, 1.2, 0.9, 0.7], ["n", 9.0, 1.2, 0.9, 0.7], ["n", 15.0, 1.05, 1.6, 0.9],
	["e", -6.0, 1.05, 1.6, 0.9], ["e", 3.0, 1.2, 0.9, 0.7],
]
const TUNNEL: Array = ["s", 0.0, FOOT, 3.5, 3.3]
const MARGIN := 0.2 # Between an opening and the skin.
const LADDER := Vector3(-18.55, 0, 5.6)

var _skin: ArrayMesh
var _gear: ArrayMesh
var _heap: ArrayMesh
var _bag: ArrayMesh
var _bags: Array[Transform3D] = []
var _climbing := false


## Runs on the reading thread.
func prepare() -> void:
	var skin := MoonSurfaceShape.new()
	for can: Array in CANS:
		_can(skin, can)
	_drum(skin)
	_dome(skin)
	# A flat roof between the cans, over the tubes.
	skin.flat([Vector3(-6, 3.3, -4.2), Vector3(6, 3.3, -4.2), Vector3(6, 3.3, 1.5), Vector3(-6, 3.3, 1.5)], Vector3.UP, DARK)
	_skin = skin.finish(null)
	var gear := MoonSurfaceShape.new()
	for port: Array in PORTS:
		_frame(gear, port)
	_make_gear(gear)
	_gear = gear.finish(null)
	_heap_up()


func _ready() -> void:
	if _skin == null:
		prepare()
	var paint := MoonSurfaceKit.paint(false, 1.5, LAND)
	_skin.surface_set_material(0, paint)
	_gear.surface_set_material(0, paint)
	MoonSurfaceKit.show_mesh(self, _skin).name = "Skin"
	MoonSurfaceKit.show_mesh(self, _gear).name = "Gear"
	MoonSurfaceKit.solid(self, _skin)
	_heap.surface_set_material(0, MoonSurfaceKit.look("dust"))
	MoonSurfaceKit.show_mesh(self, _heap).name = "Heap"
	MoonSurfaceKit.solid(self, _heap)
	_bag.surface_set_material(0, paint)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _bag
	many.instance_count = _bags.size()
	for i: int in _bags.size():
		many.set_instance_transform(i, _bags[i])
	var bags := MultiMeshInstance3D.new()
	bags.name = "Sandbags"
	bags.multimesh = many
	add_child(bags)
	_letters()
	Blocks.add_shape(self, "Sign", Vector3(9.4, 1.1, 0.2), Vector3(0, 5.0, 7.55))
	for tank: Vector3 in [Vector3(11.4, 0.9, -15.2), Vector3(14.4, 0.9, -15.2)]:
		Blocks.add_shape(self, "Tank", Vector3(2.5, 2.9, 2.5), tank)
	seat_up_there()
	handle("Climb up", Vector3(0.3, 2.2, 0.6), LADDER + Vector3(-0.25, 0.9, 0), _climb)
	MoonBase.outdoors(self)


## Up the ladder at the west end to the galley's roof. The way down is to jump.
func _climb(who: Player) -> void:
	if _climbing:
		return
	_climbing = true
	who.frozen = true
	var from := who.global_position
	var foot := to_global(LADDER + Vector3(-0.6, LAND, 0))
	var top := to_global(Vector3(-17.2, 4.32, 5.4))
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_method(func(part: float) -> void: _put(who, from.lerp(foot, part)), 0.0, 1.0, 0.4)
	tween.tween_method(func(part: float) -> void: _put(who, Vector3(foot.x, lerpf(foot.y, top.y + 0.1, part), foot.z)), 0.0, 1.0, 2.6).set_trans(Tween.TRANS_SINE)
	tween.tween_method(func(part: float) -> void: _put(who, Vector3(foot.x, top.y + 0.1, foot.z).lerp(top, part)), 0.0, 1.0, 0.7)
	tween.finished.connect(func() -> void:
		_climbing = false
		if is_instance_valid(who):
			who.frozen = false)
	for i: int in 5:
		get_tree().create_timer(0.5 + 0.5 * i).timeout.connect(func() -> void: sound("elevator_ding", LADDER, -26.0, 0.35))


func _put(who: Player, at: Vector3) -> void:
	if is_instance_valid(who):
		who.place(at)


func _exit_tree() -> void:
	if _climbing:
		_climbing = false
		var who := get_tree().get_first_node_in_group(&"player") as Player
		if who != null:
			who.frozen = false


## Somebody's favorite place, on the ridge of the galley.
func seat_up_there() -> void:
	var chair := MoonSurfaceShape.new()
	MoonSurfaceKit.folding_chair(chair, "#d2571e r0.8", "#e8e2d0 r0.8")
	chair.cylinder(0.04, 0.09, Vector3(0.45, 0.05, 0.1), ORANGE)
	var at := pivot(Vector3(-12, 4.75, 3))
	MoonSurfaceKit.show_mesh(self, chair.finish(MoonSurfaceKit.paint()), Vector3.ZERO, at)
	MoonSurfaceKit.seat(self, at.position + Vector3(0, 0.455, 0.02))


# The cans


## Along `u` from 0 to its length, with `v` across from the middle.
func _can(to: MoonSurfaceShape, can: Array) -> void:
	var along_x: bool = can[4] == "x"
	var length: float = can[2] - can[0] if along_x else can[3] - can[1]
	var half: float = (can[3] - can[1] if along_x else can[2] - can[0]) / 2.0
	var middle := Vector3((can[0] + can[2]) / 2.0, 0, (can[1] + can[3]) / 2.0)
	# u to +x and v to +z, or u to +z and v to -x.
	to.frame = Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK) if along_x else Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT),
			middle - (Vector3.RIGHT if along_x else Vector3.BACK) * length / 2.0)
	var open: String = can[7]
	var sides := "ns" if along_x else "ew" # At -v and +v.
	var ends := "we" if along_x else "ns" # At u 0 and the length.
	var paint: String = can[6]
	var top: float = can[5]
	for side: int in 2:
		var hand := -1.0 if side == 0 else 1.0
		if sides[side] in open:
			var holes: Array[Rect2] = []
			for port: Array in PORTS + [TUNNEL]:
				if port[0] != sides[side]:
					continue
				var u: float = (port[1] - can[0] if along_x else port[1] - can[1])
				if u > 0.0 and u < length:
					var margin := 0.0 if port == TUNNEL else MARGIN
					holes.append(Rect2(u - port[3] / 2.0 - margin, port[2] - margin, port[3] + margin * 2, port[4] + margin * 2))
			_strip(to, _side(holes), half + WALL, hand, length, holes, paint)
		_strip(to, _arch(half + WALL, top), 0.0, hand, length, [], paint)
	for end: int in 2:
		var out := -1.0 if end == 0 else 1.0
		var u := 0.0 if end == 0 else length
		if ends[end] in open:
			var holes: Array[Rect2] = []
			for port: Array in PORTS:
				if port[0] != ends[end]:
					continue
				var v: float = port[1] - middle.z if along_x else -(port[1] - middle.x)
				if absf(v) < half:
					holes.append(Rect2(v - port[3] / 2.0 - MARGIN, port[2] - MARGIN, port[3] + MARGIN * 2, port[4] + MARGIN * 2))
			_cap(to, u, out, half + WALL, top, holes, paint)
		elif not "h" in open or end == 0:
			_gable(to, u, out, half + WALL, top, paint)
		else: # The airlock's end, around its hatch.
			_cap(to, u, out, half + WALL, top, [Rect2(-0.85, FOOT, 1.7, 2.75 - FOOT)], paint)
	to.frame = Transform3D.IDENTITY


## The bulging side as [out, y], with a step at the top and bottom of every opening.
func _side(holes: Array[Rect2]) -> Array[Vector2]:
	var result: Array[Vector2] = BULGE.duplicate()
	for hole: Rect2 in holes:
		for y: float in [hole.position.y, hole.end.y]:
			for i: int in result.size() - 1:
				if y > result[i].y + 0.01 and y < result[i + 1].y - 0.01:
					result.insert(i + 1, Vector2(remap(y, result[i].y, result[i + 1].y, result[i].x, result[i + 1].x), y))
					break
	return result


func _arch(half: float, top: float) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for i: int in ARCH + 1:
		var a := PI / 2.0 * i / ARCH
		result.append(Vector2((half + 0.06) * cos(a), EAVE + (top - EAVE) * sin(a)))
	return result


## An outline of [out, y] drawn along a can on one side, with ribs and openings.
func _strip(to: MoonSurfaceShape, outline: Array[Vector2], base: float, hand: float, length: float, holes: Array[Rect2], paint: String) -> void:
	var normals: Array[Vector2] = []
	for i: int in outline.size():
		var way := outline[mini(i + 1, outline.size() - 1)] - outline[maxi(i - 1, 0)]
		normals.append(Vector2(way.y, -way.x).normalized())
	# Where it changes along the way: [u, how far out].
	var stops: Array[Vector2] = [Vector2(0, 0), Vector2(length, 0)]
	var count := roundi(length / 1.0)
	for i: int in range(1, count):
		var u := length * i / count
		var clear := true
		for hole: Rect2 in holes:
			clear = clear and (u < hole.position.x - 0.12 or u > hole.end.x + 0.12)
		if clear:
			stops.append_array([Vector2(u - 0.06, 0), Vector2(u - 0.045, RIB), Vector2(u + 0.045, RIB), Vector2(u + 0.06, 0)])
	for hole: Rect2 in holes:
		stops.append_array([Vector2(hole.position.x, 0), Vector2(hole.end.x, 0)])
	stops.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	for k: int in stops.size() - 1:
		var a := stops[k]
		var c := stops[k + 1]
		if c.x - a.x < 0.001:
			continue
		var is_rib := a.y > 0.0 and c.y > 0.0
		for i: int in outline.size() - 1:
			var center := Vector2((a.x + c.x) / 2.0, (outline[i].y + outline[i + 1].y) / 2.0)
			if holes.any(func(hole: Rect2) -> bool: return hole.has_point(center)):
				continue
			var corners: Array[Vector3] = []
			var ways: Array[Vector3] = []
			for corner: Array in [[a, i], [c, i], [c, i + 1], [a, i + 1]]:
				var stop: Vector2 = corner[0]
				var j: int = corner[1]
				var at := outline[j] + normals[j] * stop.y
				corners.append(Vector3(stop.x, at.y, hand * (base + at.x)))
				var way := Vector3(0, normals[j].y, hand * normals[j].x)
				if a.y != c.y:
					way = way * 0.5 + Vector3(1.0 if a.y > c.y else -1.0, 0, 0)
				ways.append(way.normalized())
			to.sheet(corners, ways, SILVER if is_rib and paint != SILVER else (WHITE if is_rib else paint))


## The rounded end of a can, with openings. `half` is where the outside of its walls is.
func _cap(to: MoonSurfaceShape, u: float, out: float, half: float, top: float, holes: Array[Rect2], paint: String) -> void:
	# The whole section, from the bottom at -v over the top to the bottom at +v.
	var right: Array[Vector2] = []
	for step: Vector2 in BULGE:
		right.append(Vector2(half + step.x, step.y))
	right.append_array(_arch(half, top).slice(1))
	var loop: Array[Vector2] = []
	for step: Vector2 in right:
		loop.append(Vector2(-step.x, step.y))
	for i: int in range(right.size() - 2, -1, -1):
		loop.append(right[i])
	# The same drawn in, as the face's edge.
	var face: Array[Vector2] = []
	var flat := half - 0.12
	for step: Vector2 in loop:
		if step.y <= EAVE + 0.01:
			face.append(Vector2(signf(step.x) * flat, step.y))
		else:
			face.append(Vector2(step.x * flat / (half + 0.06), EAVE + (step.y - EAVE) * 0.93))
	var rings: Array[Array] = [[0.0, 0.0], [0.22, 0.25], [0.36, 0.6], [0.42, 1.0]] # How far out along u, and how far in.
	var center := Vector2(0, 1.6)
	for r: int in rings.size() - 1:
		for i: int in loop.size() - 1:
			var corners: Array[Vector3] = []
			var ways: Array[Vector3] = []
			for corner: Array in [[r, i], [r, i + 1], [r + 1, i + 1], [r + 1, i]]:
				var ring: Array = rings[corner[0]]
				var at := loop[corner[1]].lerp(face[corner[1]], ring[1])
				corners.append(Vector3(u + out * float(ring[0]), at.y, at.x))
				var away := (loop[corner[1]] - center).normalized()
				var turn := float(ring[1]) * PI / 2.0
				ways.append(Vector3(out * sin(turn), away.y * cos(turn), away.x * cos(turn)).normalized())
			to.sheet(corners, ways, paint)
	# The face itself, in columns.
	var cuts: Array[float] = []
	for step: Vector2 in face:
		cuts.append(step.x)
	for hole: Rect2 in holes:
		cuts.append_array([hole.position.x, hole.end.x])
	cuts.sort()
	var height := func(v: float) -> float:
		for i: int in face.size() - 1:
			if face[i + 1].x - face[i].x > 0.0001 and v >= face[i].x - 0.0001 and v <= face[i + 1].x + 0.0001:
				return remap(v, face[i].x, face[i + 1].x, face[i].y, face[i + 1].y)
		return EAVE
	var place := u + out * 0.42
	for i: int in cuts.size() - 1:
		var a := cuts[i]
		var c := cuts[i + 1]
		if c - a < 0.001:
			continue
		var spans: Array[Vector2] = [Vector2(FOOT, INF)]
		for hole: Rect2 in holes:
			if (a + c) / 2.0 > hole.position.x and (a + c) / 2.0 < hole.end.x:
				spans = [Vector2(FOOT, hole.position.y), Vector2(hole.end.y, INF)]
		for span: Vector2 in spans:
			if span.y - span.x < 0.01:
				continue
			to.flat([Vector3(place, span.x, a), Vector3(place, span.x, c), Vector3(place, minf(span.y, height.call(c)), c), Vector3(place, minf(span.y, height.call(a)), a)],
					Vector3(out, 0, 0), paint)
	# A band of trim round the face.
	var trim: Array[Vector3] = []
	for step: Vector2 in face:
		trim.append(Vector3(place, step.y, step.x))
	to.tube(trim, 0.035, SILVER if paint != SILVER else WHITE, 5)


## Closes a vault that ends over another roof.
func _gable(to: MoonSurfaceShape, u: float, out: float, half: float, top: float, paint: String) -> void:
	var arch := _arch(half, top)
	for i: int in arch.size() - 1:
		for hand: float in [-1.0, 1.0]:
			to.flat([Vector3(u, EAVE - 0.08, hand * arch[i].x), Vector3(u, EAVE - 0.08, hand * arch[i + 1].x), Vector3(u, arch[i + 1].y, hand * arch[i + 1].x), Vector3(u, arch[i].y, hand * arch[i].x)],
					Vector3(out, 0, 0), paint)
	var trim: Array[Vector3] = []
	for step: Vector2 in arch:
		trim.append(Vector3(u, step.y, -step.x))
	for i: int in range(arch.size() - 2, -1, -1):
		trim.append(Vector3(u, arch[i].y, arch[i].x))
	to.tube(trim, 0.07, DARK, 6)


## Round the head of the elevator.
func _drum(to: MoonSurfaceShape) -> void:
	to.lathe([Vector2(2.55, 3.1), Vector2(2.7, 3.1), Vector2(2.7, 3.35), Vector2(2.5, 3.45), Vector2(2.5, 5.35), Vector2(2.62, 5.4), Vector2(2.62, 5.62), Vector2(2.45, 5.7), Vector2(2.1, 6.05), Vector2(1.4, 6.4), Vector2(0.7, 6.56), Vector2(0, 6.6)], Vector3(0, 0, -1.35), WHITE, Vector3.ZERO, 36)
	for i: int in 18:
		var a := TAU * i / 18.0
		to.rounded(Vector3(0.07, 1.7, 0.07), 0.02, Vector3(sin(a) * 2.52, 4.4, cos(a) * 2.52 - 1.35), SILVER, Vector3(0, rad_to_deg(a), 0))
	to.lathe([Vector2(2.56, 5.02), Vector2(2.56, 5.2)], Vector3(0, 0, -1.35), ORANGE, Vector3.ZERO, 36)


## Over the observatory.
func _dome(to: MoonSurfaceShape) -> void:
	var at := Vector3(15, 0, -6)
	to.lathe([Vector2(2.75, 3.6), Vector2(2.75, 4.5), Vector2(2.9, 4.55), Vector2(2.9, 4.78), Vector2(2.65, 4.82)], at, WHITE, Vector3.ZERO, 32)
	var outline: Array[Vector2] = []
	for i: int in 11:
		var a := PI / 2.0 * i / 10.0
		outline.append(Vector2(2.65 * cos(a), 4.82 + 2.55 * sin(a)))
	to.lathe(outline, at, SILVER, Vector3.ZERO, 32)
	for i: int in 12: # Seams
		var a := TAU * i / 12.0 + 0.13
		var path: Array[Vector3] = []
		for k: int in 8:
			var up := PI / 2.0 * k / 7.6
			path.append(at + Vector3(sin(a) * 2.67 * cos(up), 4.82 + 2.57 * sin(up), cos(a) * 2.67 * cos(up)))
		to.tube(path, 0.025, WHITE, 4)
	# The slit, shut, toward the south where the Earth is.
	for x: float in [-0.42, 0.42]:
		var path: Array[Vector3] = []
		for k: int in 10:
			var up := PI / 2.0 * (0.06 + 1.12 * k / 9.0)
			path.append(at + Vector3(x, 4.82 + 2.62 * sin(up), 2.68 * cos(up)))
		to.tube(path, 0.06, ORANGE, 6)


# Around the ports


## A flared surround from the wall to the skin, a ring of orange, and a shutter held up.
func _frame(to: MoonSurfaceShape, port: Array) -> void:
	var w: float = port[3]
	var h: float = port[4]
	var y: float = port[2] + h / 2.0
	match port[0] as String:
		"s": to.frame = Transform3D(Basis.IDENTITY, Vector3(port[1], y, 7))
		"n": to.frame = Transform3D(Basis(Vector3.UP, PI), Vector3(port[1], y, -12.0 if absf(port[1]) < 6.0 else -11.0))
		"w": to.frame = Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-18, y, port[1]))
		"e": to.frame = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(18, y, port[1]))
	const DEEP := 0.64
	var inner := Vector2(w / 2.0 + 0.03, h / 2.0 + 0.03)
	var outer := Vector2(w / 2.0 + MARGIN + 0.08, h / 2.0 + MARGIN + 0.08)
	var signs: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for i: int in 4:
		var a := signs[i]
		var c := signs[(i + 1) % 4]
		var middle := (a + c) / 2.0
		to.flat([Vector3(a.x * inner.x, a.y * inner.y, 0.155), Vector3(c.x * inner.x, c.y * inner.y, 0.155), Vector3(c.x * outer.x, c.y * outer.y, DEEP), Vector3(a.x * outer.x, a.y * outer.y, DEEP)],
				Vector3(-middle.x, -middle.y, 0.3), WHITE)
		to.flat([Vector3(a.x * outer.x, a.y * outer.y, 0.3), Vector3(c.x * outer.x, c.y * outer.y, 0.3), Vector3(c.x * outer.x, c.y * outer.y, DEEP), Vector3(a.x * outer.x, a.y * outer.y, DEEP)],
				Vector3(middle.x, middle.y, 0), SILVER)
		var size := Vector3(outer.x * 2 + 0.1 if i % 2 == 0 else 0.1, 0.1 if i % 2 == 0 else outer.y * 2 + 0.1, 0.07)
		to.rounded(size, 0.025, Vector3(middle.x * outer.x, middle.y * outer.y, DEEP), ORANGE)
	for bolt: Vector2 in signs:
		to.cylinder(0.025, 0.03, Vector3(bolt.x * outer.x, bolt.y * outer.y, DEEP + 0.04), SILVER, Vector3(90, 0, 0))
	# The shutter, open like an eyelid.
	var hinge := Vector3(0, outer.y + 0.09, DEEP + 0.02)
	var tilt := 48.0
	var way := Vector3(0, sin(deg_to_rad(tilt)), cos(deg_to_rad(tilt)))
	to.tube([hinge + Vector3(-outer.x, 0, 0), hinge + Vector3(outer.x, 0, 0)], 0.03, SILVER)
	to.rounded(Vector3(outer.x * 2 + 0.06, 0.05, h * 0.78), 0.02, hinge + way * (h * 0.39 + 0.03), ORANGE, Vector3(-tilt, 0, 0))
	for x: float in [-0.6, 0.6]:
		to.rounded(Vector3(0.07, 0.03, h * 0.7), 0.012, hinge + way * (h * 0.39 + 0.03) + Vector3(outer.x * x, 0.035, -0.03), WHITE, Vector3(-tilt, 0, 0))
	for x: float in [-1.0, 1.0]:
		to.tube([Vector3(x * (outer.x + 0.05), outer.y * 0.2, DEEP), hinge + way * h * 0.55 + Vector3(x * (outer.x + 0.05), 0, 0)], 0.014, SILVER, 5)
	to.frame = Transform3D.IDENTITY


# What stands on it and beside it


func _make_gear(to: MoonSurfaceShape) -> void:
	# What the base stands on, and the dark under it.
	for wall: Array in [[-18, 7, -1.9, 7], [1.9, 7, 18, 7], [-18, -11, -6, -11], [-6, -12, 6, -12], [6, -11, 18, -11], [-18, -11, -18, 7], [18, -11, 18, 7]]:
		var a := Vector3(wall[0], 0, wall[1])
		var c := Vector3(wall[2], 0, wall[3])
		var out := (c - a).normalized().cross(Vector3.UP)
		if out.dot((a + c) / 2.0 + Vector3(0, 0, 2)) < 0.0:
			out = -out
		to.flat([a + out * 0.05 + Vector3.UP * LAND, c + out * 0.05 + Vector3.UP * LAND, c + out * 0.05, a + out * 0.05], out, "#121314 r1")
		var steps := maxi(roundi(a.distance_to(c) / 3.0), 1)
		for i: int in steps:
			var at := a.lerp(c, (i + 0.5) / steps) + out * 0.3
			to.cylinder(0.24, 0.06, Vector3(at.x, LAND + 0.03, at.z), SILVER)
			to.cylinder(0.07, 0.3, Vector3(at.x, LAND + 0.18, at.z), SILVER)
			to.cylinder(0.11, 0.06, Vector3(at.x, LAND + 0.24, at.z), ORANGE)
	# Tanks behind the works, in cradles, and the pipes from them.
	for i: int in 2:
		var x := 11.4 + 3.0 * i
		var foil := FOIL if i == 0 else SILVER
		to.ball(Vector3.ONE * 2.3, Vector3(x, 1.15, -15.2), foil, Vector3.ZERO, 28)
		to.lathe([Vector2(1.17, -0.06), Vector2(1.2, -0.06), Vector2(1.2, 0.06), Vector2(1.17, 0.06)], Vector3(x, 1.15, -15.2), WHITE, Vector3.ZERO, 28)
		for k: int in 4:
			var a := TAU * (k + 0.5) / 4.0
			var out := Vector3(sin(a), 0, cos(a))
			to.tube([Vector3(x, LAND + 0.05, -15.2) + out * 1.35, Vector3(x, 1.1, -15.2) + out * 1.18], 0.045, WHITE)
			to.tube([Vector3(x, LAND + 0.05, -15.2) + out * 1.35, Vector3(x, 0.55, -15.2) + Vector3(sin(a + PI / 2), 0, cos(a + PI / 2)) * 1.22], 0.02, SILVER, 5)
			to.cylinder(0.16, 0.05, Vector3(x, LAND + 0.03, -15.2) + out * 1.35, SILVER)
		to.cylinder(0.14, 0.2, Vector3(x, 2.38, -15.2), ORANGE)
		to.tube([Vector3(x, 2.5, -15.2), Vector3(x, 2.75, -15.2), Vector3(x, 2.75, -14.0), Vector3(x, -0.2, -13.7), Vector3(x - 0.6 * i, -0.2, -11.3)], 0.045, foil)
	# Radiators on the laboratory.
	for i: int in 4:
		var x := -4.2 + 2.8 * i
		for side: float in [-1.0, 1.0]:
			to.rounded(Vector3(2.3, 0.05, 1.25), 0.02, Vector3(x, 5.32, -8 + side * 0.62), "#f2f4f0 r0.3", Vector3(side * -24, 0, 0))
			for k: int in 5:
				to.box(Vector3(0.03, 0.02, 1.2), Vector3(x - 0.9 + 0.45 * k, 5.355, -8 + side * 0.62), SILVER, Vector3(side * -24, 0, 0))
		to.tube([Vector3(x, 4.5, -8), Vector3(x, 5.55, -8)], 0.05, SILVER)
	to.tube([Vector3(-5.6, 5.56, -8), Vector3(5.4, 5.56, -8), Vector3(5.6, 5.3, -8), Vector3(5.6, 4.4, -7.4)], 0.06, ORANGE)
	# Pipes lying in the valleys between the vaults.
	for i: int in 3:
		var z := -1.0 + (i - 1) * 0.17
		to.tube([Vector3(-17.7, 3.62 + 0.05 * absf(i - 1.0), z), Vector3(-6.2, 3.62 + 0.05 * absf(i - 1.0), z)], 0.06, [SILVER, FOIL, WHITE][i])
	for x: float in [-16.0, -13.0, -10.0, -7.4]:
		to.rounded(Vector3(0.12, 0.1, 0.6), 0.03, Vector3(x, 3.68, -1), DARK)
	# Bottles on the flat roof, either side of the drum.
	for side: float in [-1.0, 1.0]:
		for i: int in 3:
			var at := Vector3(side * (3.35 + 0.85 * i), 3.32, -1.2)
			to.lathe([Vector2(0.28, 0), Vector2(0.36, 0.1), Vector2(0.36, 1.2), Vector2(0.3, 1.4), Vector2(0.1, 1.55), Vector2(0.09, 1.7), Vector2(0, 1.7)], at, [WHITE, FOIL, WHITE][i])
			to.box(Vector3(0.75, 0.07, 0.75), at + Vector3(0, 0.75, 0), ORANGE)
		to.tube([Vector3(side * 3.35, 5.0, -1.2), Vector3(side * 3.35, 5.15, -1.2), Vector3(side * 5.05, 5.15, -1.2), Vector3(side * 5.05, 5.0, -1.2)], 0.03, SILVER)
	# Vents
	for at: Vector3 in [Vector3(-14.5, 5.0, -6), Vector3(-9, 5.0, -6), Vector3(9, 4.35, -8.4), Vector3(9, 4.35, -4), Vector3(-9.5, 4.65, 3), Vector3(9.5, 4.65, 3), Vector3(14.8, 4.65, 3)]:
		to.lathe([Vector2(0.2, -0.2), Vector2(0.2, 0.3), Vector2(0.38, 0.34), Vector2(0.4, 0.42), Vector2(0.3, 0.54), Vector2(0, 0.58)], at, SILVER)
		to.lathe([Vector2(0.21, 0.05), Vector2(0.21, 0.14)], at, ORANGE)
	# Ladder at the west end.
	for z: float in [-0.24, 0.24]:
		to.tube([Vector3(LADDER.x, LAND, LADDER.z + z), Vector3(LADDER.x, 4.0, LADDER.z + z), Vector3(LADDER.x + 0.5, 4.75, LADDER.z + z), Vector3(LADDER.x + 1.0, 4.6, LADDER.z + z), Vector3(LADDER.x + 1.0, 3.85, LADDER.z + z)], 0.025, ORANGE)
	for i: int in 15:
		to.tube([Vector3(LADDER.x, LAND + 0.3 * (i + 1), LADDER.z - 0.24), Vector3(LADDER.x, LAND + 0.3 * (i + 1), LADDER.z + 0.24)], 0.018, SILVER, 5)
	# Masts with lamps: over the bunks, the control room and the drum.
	for mast: Vector3 in [Vector3(-16.6, 4.6, -6), Vector3(17.2, 4.2, 3), Vector3(0, 6.5, -1.35)]:
		var high := 5.0 if mast.x != 0.0 else 3.4
		to.tube([mast, mast + Vector3.UP * high], 0.045, WHITE)
		to.tube([mast + Vector3.UP * high, mast + Vector3.UP * (high + 1.1)], 0.018, SILVER)
		for i: int in 3:
			to.box(Vector3(1.3 - 0.35 * i, 0.03, 0.03), mast + Vector3.UP * (high * (0.62 + 0.13 * i)), SILVER, Vector3(0, 35, 0))
			var a := TAU * i / 3.0 + 0.4
			to.tube([mast + Vector3(sin(a) * 1.3, -0.35 if mast.x != 0.0 else -0.25, cos(a) * 1.3), mast + Vector3.UP * high * 0.7], 0.008, SILVER, 4)
		to.ball(Vector3(0.2, 0.26, 0.2), mast + Vector3.UP * (high + 0.06), "#ff5a28 r0.3 g1.6")
	# The board over the airlock, on struts, with its own small lamps.
	to.rounded(Vector3(9.4, 1.1, 0.12), 0.05, Vector3(0, 5.0, 7.5), WHITE)
	to.rounded(Vector3(9.56, 0.09, 0.2), 0.03, Vector3(0, 5.57, 7.5), ORANGE)
	to.rounded(Vector3(9.56, 0.09, 0.2), 0.03, Vector3(0, 4.43, 7.5), ORANGE)
	for x: float in [-4.2, -2.1, 2.1, 4.2]:
		to.tube([Vector3(x, 3.3, 7.2), Vector3(x, 4.9, 7.4)], 0.04, SILVER)
		to.tube([Vector3(x, 5.2, 7.4), Vector3(x, 4.0, 5.6)], 0.03, SILVER)
	for x: float in [-3.2, 0.0, 3.2]:
		to.tube([Vector3(x, 5.6, 7.5), Vector3(x, 5.9, 7.6), Vector3(x, 5.95, 7.95), Vector3(x, 5.85, 8.05)], 0.018, SILVER)
		to.lathe([Vector2(0.17, 0), Vector2(0.15, 0.06), Vector2(0.05, 0.13), Vector2(0, 0.14)], Vector3(x, 5.75, 8.08), ORANGE)
		to.ball(Vector3(0.14, 0.1, 0.14), Vector3(x, 5.74, 8.08), "#ffe2b0 r0.3 g2.2")
	# The station's mark, large, on the west end where the sun falls on it: a circle over three level lines.
	to.frame = Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-18.42, 2.5, -6))
	_mark(to, 0.92)
	to.frame = Transform3D(Basis.IDENTITY, Vector3(-3.95, 5.0, 7.565))
	_mark(to, 0.36)
	to.frame = Transform3D.IDENTITY


func _mark(to: MoonSurfaceShape, size: float) -> void:
	to.lathe([Vector2(size * 0.62, -0.012), Vector2(size * 0.62, 0.012), Vector2(0, 0.012)], Vector3(0, size * 0.42, 0.012), ORANGE, Vector3(90, 0, 0), 40)
	for i: int in 3:
		to.rounded(Vector3(size * (2.0 - 0.42 * i), size * 0.11, 0.024), 0.008, Vector3(0, -size * (0.42 + 0.26 * i), 0.012), "#2c3a33 r0.6")


func _letters() -> void:
	var ink := Color("26302b")
	MoonSurfaceKit.lettering(self, "STILLWATER  STATION", 1.0, Vector3(0.62, 4.98, 7.572), ink, "sign").name = "Board"
	for word: Array in [["STILLWATER", 0.95, Vector3(-18.435, 3.95, 3.0), -PI / 2.0], ["69", 1.5, Vector3(18.435, 3.85, 3.0), PI / 2.0]]:
		MoonSurfaceKit.lettering(self, word[0], word[1], word[2], ink, "sign").rotation.y = word[3]


# Dust and sandbags against the north side


func _heap_up() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_bank(tool, -18.9, -5.9, -11.35, 2.1, 3.1, 3)
	_bank(tool, -6.4, 6.3, -12.35, 0.75, 1.7, 7)
	_bank(tool, 5.9, 10.2, -11.35, 0.7, 1.6, 11)
	tool.index()
	tool.generate_normals()
	_heap = tool.commit()
	_bag = _one_bag()
	var dice := RandomNumberGenerator.new()
	dice.seed = 69
	# Rows of bags: x from, to, z, the lowest row's height, how many rows.
	for row: Array in [[-18.6, -6.6, -12.05, 1.35, 3], [-18.4, -7.0, -14.2, LAND, 2], [-6.0, 6.0, -13.4, LAND, 3], [6.4, 10.0, -12.4, LAND, 3], [16.9, 18.3, -12.3, LAND, 4], [18.9, 18.9, -10.0, LAND, 4]]:
		for r: int in row[4]:
			var count := maxi(roundi(absf(row[1] - row[0]) / 0.62), 2) - r % 2
			for i: int in count:
				var x: float = lerpf(row[0], row[1], (i + 0.5 * (r % 2)) / count)
				var z: float = row[2] + dice.randf_range(-0.05, 0.05)
				var turn := dice.randf_range(-0.12, 0.12)
				if row[0] == row[1]: # Along the east side.
					z = row[2] + 0.62 * i
					turn += PI / 2.0
				var size := dice.randf_range(0.92, 1.08)
				_bags.append(Transform3D(Basis.from_euler(Vector3(dice.randf_range(-0.08, 0.08), turn, dice.randf_range(-0.06, 0.06))).scaled(Vector3(size, 1.0, size)),
						Vector3(x, row[3] + 0.11 + 0.19 * r, z)))


## A slope of dust along a wall, `high` against it and running out over `reach`.
func _bank(tool: SurfaceTool, x0: float, x1: float, wall: float, high: float, reach: float, luck: int) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = luck
	noise.frequency = 0.22
	var long := ceili((x1 - x0) / 0.5)
	const DEEP := 9
	for i: int in long:
		for k: int in DEEP:
			var spots: Array[Vector3] = []
			for corner: Vector2i in [Vector2i(i, k), Vector2i(i + 1, k), Vector2i(i + 1, k + 1), Vector2i(i, k + 1)]:
				var x := lerpf(x0, x1, float(corner.x) / long)
				var part := float(corner.y) / DEEP
				var ends := smoothstep(0.0, 1.2, minf(x - x0, x1 - x)) * 0.95 + 0.05
				var wide := reach * (0.85 + 0.3 * noise.get_noise_1d(x * 3.0)) * (0.5 + 0.5 * ends)
				var y := high * ends * pow(1.0 - part, 1.35) * (1.0 + 0.25 * noise.get_noise_2d(x * 4.0, part * 9.0)) - 0.06 * part
				spots.append(Vector3(x, LAND + y, wall - part * wide))
			for c: int in [0, 1, 2, 0, 2, 3]:
				tool.add_vertex(spots[c])


func _one_bag() -> ArrayMesh:
	var bag := MoonSurfaceShape.new()
	bag.rounded(Vector3(0.6, 0.2, 0.34), 0.095, Vector3.ZERO, "#cfc9b8 r0.95")
	bag.box(Vector3(0.05, 0.05, 0.2), Vector3(0.31, 0, 0), "#b9b2a0 r0.95")
	bag.box(Vector3(0.12, 0.004, 0.1), Vector3(-0.1, 0.1, 0), ORANGE)
	return bag.finish(null)
