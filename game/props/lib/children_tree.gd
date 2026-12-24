class_name LibChildrenTree
extends Prop
## The hollow tree in the corner: a seat inside, a curtain to draw and a lamp like a
## small moon. Its leaves are pages, and they stir when somebody goes in.

const ROUND := 0.92
const TALL := 4.1
const DOOR := 0.62 ## Half the opening's angle.
const DOOR_TOP := 2.02
const AROUND := 72
const UP := 34
const LEAVES := 420

var is_drawn := false ## The curtain.
var is_lit := true

var _curtain: Node3D
var _pull: Interactable
var _closed := 0.0
var _moon: MeshInstance3D
var _lamp: OmniLight3D
var _switch: Interactable
var _bark: ArrayMesh
var _places: Array[Transform3D] = []


func prepare() -> void:
	if _bark == null:
		_bark = _trunk()


func _ready() -> void:
	remember()
	prepare()
	part(_bark, Vector3.ZERO).name = "Bark"
	await FloorManager.breathe(self)
	_branches()
	# Walls the player can feel, with the way in left open
	for i: int in 9:
		var a := DOOR + 0.35 + (TAU - 2.0 * DOOR - 0.7) * i / 8.0
		var shape := CollisionShape3D.new()
		var slab := BoxShape3D.new()
		slab.size = Vector3(0.62, 2.4, 0.16)
		shape.shape = slab
		shape.position = Vector3(sin(a) * (ROUND - 0.06), 1.2, cos(a) * (ROUND - 0.06))
		shape.rotation.y = a
		add_child(shape)
	_inside()
	_make_curtain()


func _radius(a: float, y: float) -> float:
	var root := 0.34 * exp(-y * 3.2) * (0.55 + 0.45 * sin(a * 5.0 + 0.8)) + 0.4 * smoothstep(3.0, TALL + 0.4, y) * (0.6 + 0.4 * sin(a * 4.0))
	var ridge := 0.028 * sin(a * 19.0 + sin(y * 1.7 + a) * 2.4) + 0.018 * sin(a * 37.0 + y * 2.3) + 0.012 * sin(y * 9.0 + a * 7.0)
	return ROUND + root + ridge


## How far the edge of the opening is from the middle, at a height.
func _half(y: float) -> float:
	if y >= DOOR_TOP:
		return 0.0
	var arch := sqrt(maxf(1.0 - pow(maxf(y - 1.15, 0.0) / (DOOR_TOP - 1.15), 2.0), 0.0))
	return DOOR * arch * (1.0 + 0.05 * sin(y * 5.0))


func _trunk() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("museum_bark"))
	var inner := ROUND - 0.12
	for y: int in UP:
		var y0 := TALL * y / UP
		var y1 := TALL * (y + 1) / UP
		var h0 := _half(y0)
		var h1 := _half(y1)
		for i: int in AROUND:
			var f0 := float(i) / AROUND
			var f1 := float(i + 1) / AROUND
			# Rings start at one lip of the opening and end at the other.
			var a00 := h0 + (TAU - 2 * h0) * f0
			var a01 := h0 + (TAU - 2 * h0) * f1
			var a10 := h1 + (TAU - 2 * h1) * f0
			var a11 := h1 + (TAU - 2 * h1) * f1
			_face(tool, [_out(a00, y0), _out(a01, y0), _out(a11, y1), _out(a10, y1)], [Vector2(a00, y0), Vector2(a01, y0), Vector2(a11, y1), Vector2(a10, y1)])
			if y1 < 2.75:
				_face(tool, [_in(a01, y0, inner), _in(a00, y0, inner), _in(a10, y1, inner), _in(a11, y1, inner)], [Vector2(a01, y0), Vector2(a00, y0), Vector2(a10, y1), Vector2(a11, y1)])
		if y0 < DOOR_TOP:
			for side: float in [1.0, -1.0]:
				var ring: Array[Vector3] = [_out(side * h0, y0), _in(side * h0, y0, inner), _in(side * h1, y1, inner), _out(side * h1, y1)]
				var ups: Array[Vector2] = [Vector2(0, y0), Vector2(0.15, y0), Vector2(0.15, y1), Vector2(0, y1)]
				if side > 0.0:
					ring = [ring[1], ring[0], ring[3], ring[2]]
				_face(tool, ring, ups)
	for i: int in 24: # A ceiling inside
		_face(tool, [_in(TAU * i / 24, 2.7, inner), _in(TAU * (i + 1) / 24, 2.7, inner), Vector3(0, 2.5, 0), Vector3(0, 2.5, 0)], [Vector2.ZERO, Vector2(0.2, 0), Vector2(0.1, 1), Vector2(0.1, 1)], true)
	tool.index()
	tool.generate_normals()
	tool.generate_tangents()
	return tool.commit()


func _out(a: float, y: float) -> Vector3: return Vector3(sin(a) * _radius(a, y), y, cos(a) * _radius(a, y))
func _in(a: float, y: float, r: float) -> Vector3: return Vector3(sin(a) * r, y, cos(a) * r)


func _face(tool: SurfaceTool, at: Array[Vector3], uv: Array[Vector2], flipped := false) -> void:
	for i: int in ([0, 1, 2, 0, 2, 3] if flipped else [0, 2, 1, 0, 3, 2]):
		tool.set_smooth_group(0)
		tool.set_uv(Vector2(uv[i].x * 0.9 / 1.1, uv[i].y / 1.1))
		tool.add_vertex(at[i])


## Boughs under the ceiling, hung with pages.
func _branches() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 77
	for way: Array in [[0.05, 1.5, 0.05], [0.75, 2.4, 0.045], [1.45, 2.0, 0.05], [-0.5, 1.0, 0.04], [2.1, 0.9, 0.04]]:
		var a: float = way[0]
		var long: float = way[1]
		var path: Array[Vector3] = []
		for i: int in 8:
			var t := i / 7.0
			var wobble := sin(t * 5.0 + a * 3.0) * 0.12 * t
			path.append(Vector3(sin(a + wobble) * (ROUND * 0.7 + long * t), 3.52 + 0.3 * sqrt(t) + 0.05 * sin(t * 9.0 + a), cos(a + wobble) * (ROUND * 0.7 + long * t)))
		tube(path, way[2], "museum_bark")
		for i: int in range(2, 8):
			var twig := path[i] + Vector3(dice.randf_range(-0.45, 0.45), dice.randf_range(-0.28, 0.12), dice.randf_range(-0.45, 0.45))
			tube([path[i], path[i].lerp(twig, 0.5) + Vector3(0, 0.04, 0), twig], 0.009, "#4a3a2a r0.9")
			for k: int in LEAVES / 30:
				var at := path[i].lerp(twig, dice.randf_range(0.2, 1.1)) + Vector3(dice.randf_range(-0.16, 0.16), dice.randf_range(-0.2, 0.02), dice.randf_range(-0.16, 0.16))
				at.y = minf(at.y, 3.98)
				_places.append(Transform3D(Basis.from_euler(Vector3(dice.randf_range(-0.9, 0.9), dice.randf() * TAU, dice.randf_range(-0.7, 0.7))).scaled(Vector3.ONE * dice.randf_range(0.8, 1.3)), at))
	var leaf := ShaderMaterial.new()
	leaf.shader = load("res://game/props/lib/children_leaf.gdshader") as Shader
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(leaf)
	var tip: Array[Vector2] = [Vector2(0, 0), Vector2(0.03, 0.035), Vector2(0.034, 0.075), Vector2(0, 0.14), Vector2(-0.034, 0.075), Vector2(-0.03, 0.035)]
	for i: int in range(1, 5):
		for p: Vector2 in [tip[0], tip[i], tip[i + 1]]:
			tool.set_uv(Vector2(p.x / 0.068 + 0.5, p.y / 0.14))
			tool.set_normal(Vector3.BACK)
			tool.add_vertex(Vector3(p.x, -p.y, absf(p.x) * 0.35))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = tool.commit()
	many.instance_count = _places.size()
	for i: int in _places.size():
		many.set_instance_transform(i, _places[i])
	var node := MultiMeshInstance3D.new()
	node.name = "Leaves"
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _inside() -> void:
	lathe([Vector2(0.62, 0), Vector2(0.64, 0.05), Vector2(0.62, 0.34), Vector2(0.6, 0.36), Vector2(0, 0.36)], Vector3(0, 0, -0.2), "#6b4a2c r0.85")
	rounded(Vector3(1.02, 0.12, 0.86), 0.055, Vector3(0, 0.41, -0.24), "#2b4270 r0.95")
	for one: Array in [[Vector3(-0.32, 0.6, -0.56), 0.45, "#c4a25a r0.95"], [Vector3(0.3, 0.6, -0.58), -0.4, "#8e3b32 r0.95"], [Vector3(0.0, 0.58, -0.62), 0.05, "#5c7f73 r0.95"]]:
		var cushion := rounded(Vector3(0.36, 0.34, 0.12), 0.055, one[0], one[2])
		cushion.rotation = Vector3(-0.28, one[1], 0.06)
	var seat := Seat.new()
	seat.position = Vector3(0, 0.47, -0.2)
	seat.size = Vector3(1.0, 0.8, 0.9)
	add_child(seat)
	seat.prompt = "Sit in the tree"
	seat.used.connect(func(_p: Player) -> void: sound("lib_children_rustle", Vector3(0, 3.4, 0.4), -14.0, 0.7))
	# A knot in the wood for a shelf, with books somebody left
	box(Vector3(0.3, 0.025, 0.16), Vector3(-0.66, 1.05, -0.3), "lib_oak_dark_loose").rotation.y = 1.1
	for i: int in 4:
		var book := box(Vector3(0.028 + 0.006 * (i % 2), 0.15 + 0.014 * (i % 3), 0.11), Vector3(-0.69 + i * 0.012, 1.14, -0.4 + i * 0.042), ["#8e3b32 r0.7", "#a8823e r0.7", "#22355c r0.7", "#5c7f73 r0.7"][i])
		book.rotation.y = 1.1 + PI / 2 - PI / 2
	tube([Vector3(0.1, 2.6, -0.1), Vector3(0.1, 1.95, -0.1)], 0.004, "#3a2f28 r0.8")
	_moon = ball(0.095, Vector3(0.1, 1.86, -0.1), "#ffe6b4 r0.6 g1.9")
	_lamp = lamp(Vector3(0.1, 1.72, 0.0), Color("ffd6a0"), 0.75, 2.2)
	_switch = handle("Turn off the lamp", Vector3(0.26, 0.3, 0.26), Vector3(0.1, 1.86, -0.1), func(_p: Player) -> void: light(not is_lit))


func _make_curtain() -> void:
	tube([Vector3(-0.62, 1.86, 0.93), Vector3(0, 1.9, 1.0), Vector3(0.62, 1.86, 0.93)], 0.012, "lib_brass_loose")
	_curtain = pivot(Vector3(-0.58, 0, 0.98))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color("27407a")
	cloth.roughness = 0.95
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(cloth)
	var n := 60
	for y: int in 5:
		for x: int in n + 1:
			var u := float(x) / n
			var fold := sin(u * TAU * 9.0) * (0.022 + 0.012 * y / 4.0)
			tool.add_vertex(Vector3(u * 1.16, 1.87 - 1.8 * y / 4.0, 0.045 * sin(u * PI) + fold))
	for y: int in 4:
		for x: int in n:
			var i := y * (n + 1) + x
			for k: int in [i, i + 1, i + n + 2, i, i + n + 2, i + n + 1]:
				tool.add_index(k)
	tool.generate_normals()
	part(tool.commit(), Vector3.ZERO, _curtain)
	_pull = handle("Close the curtain", Vector3(0.24, 1.7, 0.2), Vector3(-0.5, 1.0, 1.02), func(_p: Player) -> void: draw_curtain(not is_drawn))
	# Inside, for whoever is sitting there
	_curtain.scale.x = 0.16


func draw_curtain(shut: bool, quietly := false) -> void:
	is_drawn = shut
	_pull.prompt = "Open the curtain" if shut else "Close the curtain"
	if quietly:
		_closed = 1.0 if shut else 0.0
		_curtain.scale.x = lerpf(0.16, 1.0, _closed)
	else:
		sound("lib_children_curtain", Vector3(0, 1.8, 1.0), -7.0)


func light(on: bool, quietly := false) -> void:
	is_lit = on
	_lamp.visible = on
	_moon.mesh.surface_set_material(0, Blocks.material("#ffe6b4 r0.6 g1.9" if on else "#c9bfa6 r0.7"))
	_switch.prompt = "Turn off the lamp" if on else "Turn on the lamp"
	if not quietly:
		sound("lib_children_click", Vector3(0, 1.8, 0), -8.0)


func _process(delta: float) -> void:
	var goal := 1.0 if is_drawn else 0.0
	if _closed != goal:
		_closed = move_toward(_closed, goal, delta * 1.3)
		_curtain.scale.x = lerpf(0.16, 1.0, smoothstep(0.0, 1.0, _closed))


func capture() -> Variant:
	return {"drawn": is_drawn, "lit": is_lit}


func restore(state: Variant) -> void:
	draw_curtain(bool((state as Dictionary).get("drawn", false)), true)
	light(bool((state as Dictionary).get("lit", true)), true)
