class_name LibChildrenBoat
extends Prop
## The reading boat: a real rowing boat full of cushions, with a quilt for a sail and
## a lamp on its mast. It rocks for whoever climbs in, and a little after they have gone.

const LONG := 2.9
const BEAM := 1.12
const DEEP := 0.44
const STATIONS := 17
const RIBS := 9

var is_lit := true

var _hull: Node3D
var _seats: Array[Seat] = []
var _swing := 0.0
var _phase := 0.0
var _lamp: OmniLight3D
var _glass: MeshInstance3D
var _switch: Interactable
var _sail: MeshInstance3D


func _ready() -> void:
	remember()
	_hull = pivot(Vector3.ZERO)
	part(_planks(false), Vector3.ZERO, _hull)
	part(_planks(true), Vector3.ZERO, _hull)
	for side: float in [-1.0, 1.0]:
		var edge: Array[Vector3] = []
		for i: int in STATIONS:
			edge.append(_at(float(i) / (STATIONS - 1), side, 1.0) + Vector3(side * 0.008, 0.008, 0))
		tube(edge, 0.022, "lib_oak_dark_loose", _hull)
	tube([_at(0.0, 0, 0.0) + Vector3(0, 0, 0.0), _at(0.0, 0, 1.0) + Vector3(0, 0.14, -0.05)], 0.032, "lib_oak_dark_loose", _hull)
	var keel: Array[Vector3] = []
	for i: int in STATIONS:
		keel.append(_at(float(i) / (STATIONS - 1), 0, 0.0) + Vector3(0, -0.012, 0))
	tube(keel, 0.026, "lib_oak_dark_loose", _hull)
	for i: int in 6: # Ribs inside
		var rib: Array[Vector3] = []
		for k: int in 13:
			rib.append(_at(0.18 + i * 0.13, k / 6.0 - 1.0, -1.0) + Vector3(0, 0.016, 0))
		tube(rib, 0.011, "lib_oak_dark_loose", _hull)
	box(Vector3(0.9, 0.028, 0.2), Vector3(0, 0.36, -0.52), "lib_oak_loose", _hull) # The thwart the mast stands in
	box(Vector3(0.62, 0.02, 1.7), Vector3(0, 0.14, 0.25), "lib_oak_loose", _hull)
	await FloorManager.breathe(self)
	_cushions()
	_make_mast()
	for spot: Array in [[Vector3(0, 0.42, 0.72), PI, "Climb in and read"], [Vector3(0, 0.4, -0.12), 0.0, "Climb in"]]:
		var seat := Seat.new()
		seat.size = Vector3(0.95, 0.9, 0.85)
		seat.position = spot[0]
		seat.rotation.y = spot[1]
		_hull.add_child(seat)
		seat.prompt = spot[2]
		seat.used.connect(func(_p: Player) -> void: rock(0.075))
		_seats.append(seat)
	handle("Give the boat a push", Vector3(0.5, 0.3, 0.3), Vector3(0, 0.5, -LONG / 2 + 0.02), func(_p: Player) -> void: rock(0.12))
	Blocks.add_shape(self, "Hull", Vector3(BEAM * 0.92, 0.42, LONG * 0.8), Vector3(0, 0.21, 0.05))


## A point of the hull: along 0 (bow) to 1 (stern), across -1 to 1, and how high up its
## side, 0 to 1. With a height below 0, a point on the inside by `across` alone.
func _at(along: float, across: float, high: float) -> Vector3:
	var z := (along - 0.5) * LONG
	var full := pow(sin(PI * minf(along * 0.86 + 0.02, 1.0)), 0.62) if along < 0.58 else lerpf(1.0, 0.7, pow((along - 0.58) / 0.42, 1.8))
	full = clampf(full, 0.02, 1.0)
	var sheer := 0.17 * pow(absf(along - 0.55) / 0.55, 2.2)
	var rocker := 0.06 * pow(absf(along - 0.5) * 2.0, 2.4)
	if high < 0.0:
		var u := absf(across)
		return Vector3(signf(across) * BEAM / 2 * full * sin(u * PI / 2) * 0.97, 0.04 + rocker + (DEEP + sheer - rocker) * pow(1.0 - cos(u * PI / 2), 1.1), z)
	var a := high * PI / 2
	return Vector3(across * BEAM / 2 * full * sin(a), 0.04 + rocker + (DEEP + sheer - rocker) * pow(1.0 - cos(a), 1.1), z)


## Lapped planks, one strake over the next.
func _planks(inside: bool) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var strakes := 6
	for side: float in [-1.0, 1.0]:
		for s: int in strakes:
			var low := float(s) / strakes
			var high := float(s + 1) / strakes + 0.02
			var out := 0.0 if inside else 0.012
			for i: int in STATIONS - 1:
				var a := float(i) / (STATIONS - 1)
				var c := float(i + 1) / (STATIONS - 1)
				var corners: Array[Vector3] = [_at(a, side, low) + Vector3(side * out, -out * 0.6, 0), _at(c, side, low) + Vector3(side * out, -out * 0.6, 0), _at(c, side, high), _at(a, side, high)]
				if inside:
					for k: int in 4:
						corners[k] -= Vector3(side * 0.012, 0, 0)
				_quad(tool, corners, (side > 0.0) != inside)
	if not inside: # The transom
		for s: int in strakes:
			var low := float(s) / strakes
			var high := float(s + 1) / strakes
			_quad(tool, [_at(1, -1, low), _at(1, 1, low), _at(1, 1, high), _at(1, -1, high)], false)
			_quad(tool, [_at(1, -1, low) - Vector3(0, 0, 0.02), _at(1, 1, low) - Vector3(0, 0, 0.02), _at(1, 1, high) - Vector3(0, 0, 0.02), _at(1, -1, high) - Vector3(0, 0, 0.02)], true)
	tool.generate_normals()
	tool.set_material(Blocks.material("#5c7f73 r0.55" if not inside else "#b98e58 r0.6"))
	return tool.commit()


func _quad(tool: SurfaceTool, corners: Array[Vector3], flipped: bool) -> void:
	for i: int in ([0, 1, 2, 0, 2, 3] if flipped else [0, 2, 1, 0, 3, 2]):
		tool.set_smooth_group(-1)
		tool.add_vertex(corners[i])


func _cushions() -> void:
	for one: Array in [[Vector3(0.62, 0.15, 0.62), Vector3(0, 0.29, 0.72), "#8e3b32 r0.95", 0.0], [Vector3(0.56, 0.14, 0.52), Vector3(0, 0.26, 0.12), "#2b4270 r0.95", 0.1], [Vector3(0.54, 0.14, 0.42), Vector3(0, 0.27, -0.24), "#a8823e r0.95", -0.08],
		[Vector3(0.44, 0.36, 0.13), Vector3(0.03, 0.5, 1.13), "#c4a25a r0.95", 0.12], [Vector3(0.3, 0.3, 0.12), Vector3(-0.3, 0.42, 0.98), "#5c7f73 r0.95", 0.6], [Vector3(0.34, 0.3, 0.12), Vector3(0.33, 0.42, 0.42), "#6e4a6a r0.95", -1.3]]:
		var size: Vector3 = one[0]
		var cushion := rounded(size, minf(size.y, size.z) * 0.46, one[1], one[2], _hull)
		cushion.rotation.y = one[3]
		if size.z < 0.2:
			cushion.rotation.x = -0.25


func _make_mast() -> void:
	tube([Vector3(0, 0.1, -0.52), Vector3(0, 2.5, -0.52)], 0.028, "lib_oak_loose", _hull)
	tube([Vector3(0, 2.28, -0.50), Vector3(0, 0.98, -0.5)], 0.006, "#d9c9a0 r0.9", _hull)
	tube([Vector3(-0.62, 2.22, -0.49), Vector3(0.62, 2.22, -0.49)], 0.018, "lib_oak_dark_loose", _hull)
	tube([Vector3(-0.62, 2.22, -0.49), Vector3(0, 2.44, -0.52), Vector3(0.62, 2.22, -0.49)], 0.005, "#d9c9a0 r0.9", _hull)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/grand_library/children/quilt.webp") as Texture2D
	paint.roughness = 0.95
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	var n := 12
	for y: int in n + 1:
		for x: int in n + 1:
			var u := float(x) / n
			var v := float(y) / n
			tool.set_uv(Vector2(u, v))
			tool.add_vertex(Vector3((u - 0.5) * 1.2, 2.2 - v * 1.2 + 0.05 * sin(PI * u) * v * v, -0.47 + 0.2 * sin(PI * u) * sin(PI * (0.15 + v * 0.75)) + 0.012 * sin(u * 24.0) * (1.0 - v)))
	for y: int in n:
		for x: int in n:
			var i := y * (n + 1) + x
			for k: int in [i, i + 1, i + n + 2, i, i + n + 2, i + n + 1]:
				tool.add_index(k)
	tool.generate_normals()
	_sail = part(tool.commit(), Vector3.ZERO, _hull)
	_sail.name = "Sail"
	for x: float in [-1.0, 1.0]:
		tube([Vector3(x * 0.59, 1.02, -0.44), Vector3(x * 0.5, 0.5, -0.2)], 0.004, "#d9c9a0 r0.9", _hull)
	# The lamp hangs on an arm over the reader's end.
	tube([Vector3(0, 2.44, -0.52), Vector3(0, 2.52, -0.3), Vector3(0, 2.46, -0.12)], 0.009, "lib_brass_loose", _hull)
	var lantern := pivot(Vector3(0, 2.28, -0.12), _hull)
	lathe([Vector2(0.055, 0), Vector2(0.06, 0.012), Vector2(0.05, 0.02), Vector2(0, 0.021)], Vector3(0, -0.02, 0), "lib_brass_loose", lantern)
	lathe([Vector2(0.06, 0.12), Vector2(0.035, 0.15), Vector2(0.012, 0.165), Vector2(0.012, 0.185), Vector2(0, 0.186)], Vector3.ZERO, "lib_brass_loose", lantern)
	for i: int in 4:
		var a := TAU * i / 4.0 + 0.6
		tube([Vector3(sin(a) * 0.05, 0, cos(a) * 0.05), Vector3(sin(a) * 0.05, 0.125, cos(a) * 0.05)], 0.003, "lib_brass_loose", lantern)
	_glass = ball(0.04, Vector3(0, 0.06, 0), "#ffcf86 r0.4 g3", lantern)
	_lamp = lamp(Vector3(0, 0.02, 0.05), Color("ffc98a"), 0.9, 3.4, lantern)
	_switch = handle("Turn down the lamp", Vector3(0.3, 0.42, 0.3), Vector3(0, 0.05, 0), func(_p: Player) -> void: light(not is_lit), lantern)


func light(on: bool, quietly := false) -> void:
	is_lit = on
	_lamp.visible = on
	_glass.mesh.surface_set_material(0, Blocks.material("#ffcf86 r0.4 g3" if on else "#b59a6c r0.4"))
	_switch.prompt = "Turn down the lamp" if on else "Turn up the lamp"
	if not quietly:
		sound("lib_children_click", Vector3(0, 2.2, 0), -8.0)


func rock(amount: float) -> void:
	_swing = maxf(_swing, amount)
	sound("lib_children_push", Vector3(0, 0.2, 0), -10.0)
	sound("lib_children_swell", Vector3(0, 0.1, 0), -14.0)


func _process(delta: float) -> void:
	var busy := _seats.any(func(seat: Seat) -> bool: return seat.sitter != null)
	var rest := 0.03 if busy else 0.0
	if rest == 0.0 and _swing < 0.001:
		return
	_phase += delta * 1.55
	_swing = lerpf(_swing, rest, 1.0 - exp(-delta * 0.3))
	_hull.rotation = Vector3(sin(_phase * 0.62) * _swing * 0.35, 0, sin(_phase) * _swing)
	_hull.position.y = _swing * 0.12 * (1.0 + sin(_phase * 0.5))


func capture() -> Variant:
	return {"lit": is_lit}


func restore(state: Variant) -> void:
	light(bool((state as Dictionary).get("lit", true)), true)
