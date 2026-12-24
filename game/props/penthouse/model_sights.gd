class_name PenthouseSights
extends Node3D
## Small things out in the real city for the telescope to find. The telescope
## makes this node while someone is looking and frees it afterwards.
##
## `at` counts from the street under the tower. Every place was checked against
## the city's own meshes, so none is inside a wall or behind one.

## `power` is the widest view, in degrees, in which the thing counts as seen.
const LIST: Array[Dictionary] = [
	{"id": "table", "at": Vector3(640.75, 66.0, -328.3), "yaw": -90.0, "power": 3.2, "lift": 1.6,
		"hint": "Far side of the park, a bay window. Laid for two.", "said": "A table for two. One chair is pulled out."},
	{"id": "chess", "at": Vector3(117.2, 134.4, -92.3), "yaw": -38.0, "power": 4.5, "lift": 0.8,
		"hint": "Close by and far down. A game on a roof.", "said": "Chess on a roof. A piece has moved since last night."},
	{"id": "morse", "at": Vector3(-377.4, 219.2, -667.9), "yaw": 30.0, "power": 4.0, "lift": 19.0,
		"hint": "A red light that is not a warning. Read it.", "said": "Two short. Three short, one long. Long, short, two long. It spells IVY."},
	{"id": "rowboat", "at": Vector3(60, 0.1, -1240), "yaw": 0.0, "power": 3.0, "lift": 0.8,
		"hint": "The big lake. Somebody left a lantern on.", "said": "A rowboat adrift. The lantern is lit. The oars are in."},
	{"id": "laundry", "at": Vector3(-256.3, 50.7, -596.1), "yaw": 23.0, "power": 3.0, "lift": 1.6,
		"hint": "West side, low roof. Washing that never dries.", "said": "Eight shirts, all the same size. Still wet."},
	{"id": "hotel", "at": Vector3(-400.7, 132.6, -496.0), "yaw": 35.0, "power": 6.0, "lift": 6.0,
		"hint": "West. A hotel with one letter out.", "said": "Hotel Chere. The C is out. Hotel here."},
	{"id": "telescope", "at": Vector3(-64.8, 290.2, -98.0), "yaw": 38.0, "power": 5.0, "lift": 1.5,
		"hint": "The next roof over. I did not put it there.", "said": "Another telescope. It is pointed at you."},
	{"id": "window", "at": Vector3(94.38, 297.0, -46.4), "yaw": -90.0, "power": 6.0, "lift": 0.0,
		"hint": "Hard right, the neighbor. It knows when you look.", "said": "The light went out."},
	{"id": "ferry", "at": Vector3(-1500, 0.2, -2100), "yaw": -20.0, "power": 3.2, "lift": 5.0,
		"hint": "The river, northwest. It never docks.", "said": "The ferry. Every light on, nobody at the rail."},
	{"id": "carousel", "at": Vector3(224, 0.0, -462), "yaw": 0.0, "power": 5.0, "lift": 3.0,
		"hint": "In the park, among the trees. Still turning.", "said": "The carousel is running. All the horses are free."},
	{"id": "television", "at": Vector3(576.6, 23.5, -511.4), "yaw": -49.0, "power": 2.6, "lift": 0.8,
		"hint": "East side. A good chair and a bad program.", "said": "An armchair and a television. Nothing is on. It is on."},
	{"id": "clock", "at": Vector3(648.1, 88.9, -505.7), "yaw": -52.0, "power": 4.0, "lift": 6.4,
		"hint": "East side, a clock with a lit face. Check yours.", "said": "9:40. That one too."},
]
const MORSE := ".. ...- -.--" # IVY
const DOT_SECONDS := 0.28

var _time := 0.0
var _morse: Array[float] = [] # Times at which the red light changes.
var _nodes: Dictionary[String, Node3D] = {}
var _red: Array[Node3D] = []
var _boat: Node3D
var _ferry: Node3D
var _wheel: Node3D
var _horses: Array[Node3D] = []
var _static: MeshInstance3D
var _lit: Node3D
var _letter: MeshInstance3D
var _dark_for := 0.0
var _stare := 0.0


static func find(id: String) -> Dictionary:
	for sight: Dictionary in LIST:
		if sight.id == id:
			return sight
	return {}


func _init() -> void:
	name = "Sights"
	top_level = true


func _ready() -> void:
	global_transform = Transform3D.IDENTITY
	for sight: Dictionary in LIST:
		var node := Node3D.new()
		node.name = String(sight.id).to_pascal_case()
		node.position = sight.at
		node.rotation.y = deg_to_rad(sight.yaw)
		add_child(node)
		_nodes[sight.id] = node
		call(&"_make_" + String(sight.id), node)
	for node: Node in find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).layers = City.OUTDOORS
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var clock := 0.0
	for letter: String in MORSE:
		if letter == " ":
			clock += 2.0
			continue
		_morse.append(clock)
		clock += 3.0 if letter == "-" else 1.0
		_morse.append(clock)
		clock += 1.0
	_morse.append(clock + 6.0) # A long pause, then again.


## The middle of a sight, wherever it has moved to.
func place_of(id: String) -> Vector3:
	return (_boat if id == "rowboat" else _nodes[id]).global_position + Vector3.UP * float(find(id).lift)


## What the telescope looks at: `off` is how far a sight is from the middle, in
## degrees, and `field` the width of the view. True once the window has gone dark.
func watch_window(off: float, field: float, delta: float) -> bool:
	if _dark_for > 0.0:
		if off > field: # Only once nobody is looking.
			_dark_for -= delta
			if _dark_for <= 0.0:
				_lit.show()
		return true
	_stare = _stare + delta if off < field * 0.3 and field <= 6.0 else 0.0
	if _stare > 1.3:
		_stare = 0.0
		_dark_for = 14.0
		_lit.hide()
		return true
	return false


func _process(delta: float) -> void:
	_time += delta
	var beat := fposmod(_time / DOT_SECONDS, _morse.back())
	var on := false
	for i: int in range(0, _morse.size() - 1, 2):
		on = on or (beat >= _morse[i] and beat < _morse[i + 1])
	for part: Node3D in _red:
		part.visible = on
	_boat.position = Vector3(sin(_time * 0.021) * 14.0, sin(_time * 0.9) * 0.03, cos(_time * 0.017) * 9.0)
	_boat.rotation = Vector3(sin(_time * 0.7) * 0.02, _time * 0.03, sin(_time * 1.1) * 0.03)
	_ferry.position.z = -2100 + sin(_time * 0.01) * 180.0
	_wheel.rotation.y = -_time * 0.35
	for i: int in _horses.size():
		_horses[i].position.y = 1.5 + sin(_time * 1.5 + i * 1.9) * 0.35
	var snow := 0.55 + 0.3 * sin(_time * 23.0) * sin(_time * 7.7) + 0.15 * sin(_time * 61.0)
	(_static.mesh.surface_get_material(0) as StandardMaterial3D).emission_energy_multiplier = snow * 2.6
	_letter.visible = fposmod(_time, 9.0) < 0.05 or absf(fposmod(_time, 9.0) - 0.2) < 0.03


func _add(parent: Node3D, mesh: Mesh, at: Vector3, turn := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.rotation = turn
	parent.add_child(node)
	return node


func _box(parent: Node3D, size: Vector3, at: Vector3, paint: String, turn := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = Blocks.material(paint)
	return _add(parent, mesh, at, turn)


func _rod(parent: Node3D, radius: float, height: float, at: Vector3, paint: String, top := -1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top < 0.0 else top
	mesh.height = height
	mesh.radial_segments = 14
	mesh.material = Blocks.material(paint)
	return _add(parent, mesh, at)


func _bar(parent: Node3D, points: Array[Vector3], radius: float, paint: String) -> MeshInstance3D:
	return _add(parent, Shapes.tube(PackedVector3Array(points), radius, Blocks.material(paint), 6), Vector3.ZERO)


func _glow(parent: Node3D, size: float, at: Vector3, color: Color, strength := 1.0) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/props/penthouse/model_glow.gdshader")
	paint.set_shader_parameter(&"tint", color)
	paint.set_shader_parameter(&"strength", strength)
	mesh.material = paint
	var node := _add(parent, mesh, at)
	node.scale = Vector3.ONE * size
	node.extra_cull_margin = size
	return node


func _chair(parent: Node3D, at: Vector3, turn: float, paint: String) -> Node3D:
	var chair := Node3D.new()
	chair.position = at
	chair.rotation.y = turn
	parent.add_child(chair)
	_box(chair, Vector3(0.46, 0.06, 0.46), Vector3(0, 0.46, 0), paint)
	_box(chair, Vector3(0.44, 0.55, 0.05), Vector3(0, 0.78, -0.21), paint)
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.2, 0.2]:
			_box(chair, Vector3(0.045, 0.46, 0.045), Vector3(x, 0.23, z), paint)
	return chair


## Each `_make_` builds one sight standing at the origin and facing +Z.
func _make_table(root: Node3D) -> void:
	root.scale = Vector3.ONE * 1.25
	var stone := "#6a6256 r0.9"
	_box(root, Vector3(4.6, 0.35, 2.1), Vector3(0, -0.18, 0.85), stone)
	_box(root, Vector3(3.6, 0.3, 1.5), Vector3(0, -0.5, 0.6), stone)
	_box(root, Vector3(4.6, 0.35, 2.1), Vector3(0, 3.1, 0.85), stone)
	_box(root, Vector3(4.0, 0.3, 1.7), Vector3(0, 3.4, 0.7), stone)
	_box(root, Vector3(4.2, 2.95, 0.1), Vector3(0, 1.45, 0.02), "#a8703c g0.55")
	_box(root, Vector3(1.0, 0.75, 0.05), Vector3(-1.2, 1.85, 0.09), "#c8a860 g0.4")
	_box(root, Vector3(0.88, 0.63, 0.05), Vector3(-1.2, 1.85, 0.1), "#28483e g0.35")
	for x: float in [-2.15, -0.75, 0.75, 2.15]:
		_box(root, Vector3(0.11 if absf(x) < 1.0 else 0.2, 2.95, 0.11), Vector3(x, 1.45, 1.75), "#2c2a28 r0.6")
	_box(root, Vector3(4.4, 0.08, 0.11), Vector3(0, 2.35, 1.75), "#2c2a28 r0.6")
	_box(root, Vector3(4.2, 0.04, 1.8), Vector3(0, 0.02, 0.9), "#5a3420 g0.25")
	_rod(root, 0.62, 0.72, Vector3(0, 0.38, 0.95), "#efe6d2 g0.75", 0.56)
	_rod(root, 0.62, 0.03, Vector3(0, 0.75, 0.95), "#fff6e2 g0.95")
	for side: float in [-1.0, 1.0]:
		_rod(root, 0.14, 0.02, Vector3(side * 0.34, 0.78, 0.98), "#a8c0b4 g0.6")
		_rod(root, 0.045, 0.2, Vector3(side * 0.2, 0.86, 0.78), "#d8c890 g0.8", 0.06)
		_box(root, Vector3(0.08, 0.02, 0.2), Vector3(side * 0.53, 0.78, 0.98), "#9a4028 g0.5")
	_rod(root, 0.02, 0.28, Vector3(0, 0.9, 0.95), "#f4ead0 g0.8")
	_add(root, Shapes.sphere(Vector3(0.05, 0.11, 0.05), Blocks.material("#ffdf90 g8"), 8), Vector3(0, 1.1, 0.95))
	_chair(root, Vector3(-1.02, 0.02, 0.95), PI / 2.0, "#4a2a18 g0.25")
	_chair(root, Vector3(1.38, 0.02, 1.05), -PI / 2.0 + 0.6, "#4a2a18 g0.25")
	_rod(root, 0.3, 0.26, Vector3(0, 2.45, 0.95), "#ffd090 g3", 0.16)
	_glow(root, 4.0, Vector3(0, 1.3, 1.9), Color(1.0, 0.65, 0.32), 0.7)


func _make_chess(root: Node3D) -> void:
	root.scale = Vector3.ONE * 1.3
	_box(root, Vector3(3.4, 0.05, 2.6), Vector3(0, 0.03, 0), "#5a2a22 r0.95")
	_box(root, Vector3(3.1, 0.05, 2.3), Vector3(0, 0.036, 0), "#7a3a2a r0.95")
	_rod(root, 0.06, 0.7, Vector3(0, 0.37, 0), "#2a1c14 r0.5")
	_box(root, Vector3(1.0, 0.06, 1.0), Vector3(0, 0.73, 0), "#2a1a10 r0.4")
	var tile := BoxMesh.new()
	tile.size = Vector3(0.105, 0.01, 0.105)
	tile.material = Blocks.material("#e8d8b0 r0.5 g0.15")
	var light: Array[Transform3D] = []
	for i: int in 64:
		if (i + i / 8) % 2 == 0:
			light.append(Transform3D(Basis.IDENTITY, _square(i % 8, i / 8) + Vector3.UP * 0.768))
	PenthouseModelKit.many(root, tile, light)
	# One piece is somewhere else every time.
	var nights := int(Facts.value("penthouse.telescope_nights", 0))
	var bishop: Vector2i = [Vector2i(2, 3), Vector2i(3, 4), Vector2i(4, 5), Vector2i(3, 2), Vector2i(1, 2)][nights % 5]
	for side: Array in [["#efe2c0 r0.4 g0.12", [Vector2i(6, 7), Vector2i(5, 6), Vector2i(6, 6), Vector2i(7, 5), Vector2i(3, 7), Vector2i(0, 6), Vector2i(1, 5), bishop]],
			["#241410 r0.4", [Vector2i(6, 0), Vector2i(5, 1), Vector2i(6, 1), Vector2i(7, 1), Vector2i(4, 2), Vector2i(0, 1), Vector2i(1, 1), Vector2i(3, 0), Vector2i(5, 3)]]]:
		for i: int in (side[1] as Array).size():
			var place: Vector2i = side[1][i]
			var tall := 0.17 if i in [0, 7] else (0.13 if i in [4, 8] else 0.085)
			var at := _square(place.x, place.y) + Vector3.UP * (0.775 + tall / 2.0)
			_rod(root, 0.036, tall, at, side[0], 0.016)
			_add(root, Shapes.sphere(Vector3.ONE * 0.042, Blocks.material(side[0]), 8), at + Vector3.UP * tall * 0.5)
	_chair(root, Vector3(0.05, 0.06, 1.0), PI, "#8a5a34 r0.6")
	_chair(root, Vector3(-0.1, 0.06, -1.12), 0.35, "#8a5a34 r0.6")
	_rod(root, 0.025, 1.9, Vector3(1.05, 0.98, -0.55), "#b08a48 m0.8 r0.3")
	_rod(root, 0.16, 0.04, Vector3(1.05, 0.08, -0.55), "#b08a48 m0.8 r0.3")
	_rod(root, 0.26, 0.28, Vector3(1.05, 1.95, -0.55), "#ffcf8a g3.5", 0.15)
	_glow(root, 3.4, Vector3(1.05, 1.9, -0.55), Color(1.0, 0.68, 0.35), 0.55)
	_glow(root, 2.4, Vector3(0.2, 0.9, 0), Color(1.0, 0.68, 0.35), 0.35)


func _square(column: int, row: int) -> Vector3:
	return Vector3((column - 3.5) * 0.11, 0, (row - 3.5) * 0.11)


func _make_morse(root: Node3D) -> void:
	var steel := "#5a4038 r0.7"
	for leg: int in 3:
		var foot := Vector3(sin(leg * TAU / 3.0), 0, cos(leg * TAU / 3.0))
		_bar(root, [foot * 1.5, foot * 0.25 + Vector3.UP * 18.0], 0.09, steel)
		for i: int in 9:
			var next := Vector3(sin((leg + 1) * TAU / 3.0), 0, cos((leg + 1) * TAU / 3.0))
			var low := i * 2.0
			_bar(root, [foot * lerpf(1.5, 0.25, low / 18.0) + Vector3.UP * low, next * lerpf(1.5, 0.25, (low + 2.0) / 18.0) + Vector3.UP * (low + 2.0)], 0.04, steel)
	_rod(root, 0.3, 0.1, Vector3(0, 18.1, 0), steel)
	_rod(root, 0.3, 0.7, Vector3(0, 18.6, 0), "#4a1410 r0.2")
	var lamp := _rod(root, 0.31, 0.6, Vector3(0, 18.6, 0), "#ff2a18 g9")
	_rod(root, 0.33, 0.12, Vector3(0, 19.0, 0), steel, 0.1)
	_bar(root, [Vector3(0, 19, 0), Vector3(0, 24, 0)], 0.04, steel)
	_red = [lamp, _glow(root, 9.0, Vector3(0, 18.6, 0), Color(1.0, 0.12, 0.06), 1.3)]


func _make_rowboat(root: Node3D) -> void:
	_boat = Node3D.new()
	_boat.scale = Vector3.ONE * 1.35
	root.add_child(_boat)
	root = _boat
	var hull := Shapes.lathe(PackedVector2Array([Vector2(0, -0.12), Vector2(0.3, -0.1), Vector2(0.72, 0.1), Vector2(0.95, 0.42), Vector2(1.0, 0.46), Vector2(0.94, 0.46), Vector2(0.88, 0.4), Vector2(0.66, 0.12), Vector2(0, 0.04)]),
			Blocks.material("#b8ac90 r0.7"), 20, Vector2(0.85, 2.5))
	_add(root, hull, Vector3.ZERO)
	_box(root, Vector3(1.5, 0.05, 0.3), Vector3(0, 0.33, 0.2), "#5a3420 r0.7")
	_box(root, Vector3(1.2, 0.05, 0.3), Vector3(0, 0.35, -1.45), "#5a3420 r0.7")
	_box(root, Vector3(1.2, 0.05, 0.34), Vector3(0, 0.35, 1.6), "#5a3420 r0.7")
	for side: float in [-1.0, 1.0]:
		_bar(root, [Vector3(side * 0.3, 0.42, 1.7), Vector3(side * 0.42, 0.47, -1.0)], 0.03, "#8a6238 r0.6")
		_box(root, Vector3(0.18, 0.03, 0.6), Vector3(side * 0.43, 0.48, -1.2), "#8a6238 r0.6", Vector3(0, side * -0.05, 0))
	_rod(root, 0.1, 0.05, Vector3(0, 0.4, -1.45), "#2a2622 r0.5")
	_rod(root, 0.075, 0.2, Vector3(0, 0.52, -1.45), "#ffcc7a g7")
	_rod(root, 0.11, 0.09, Vector3(0, 0.66, -1.45), "#2a2622 r0.5", 0.02)
	_box(root, Vector3(0.5, 0.06, 0.4), Vector3(0.1, 0.39, 0.2), "#1f5444 r0.9", Vector3(0, 0.3, 0)) # A folded rug.
	_glow(root, 5.0, Vector3(0, 0.6, -1.45), Color(1.0, 0.66, 0.3), 0.8)
	for i: int in 4: # The light again, broken up on the water.
		_glow(root, 1.6 - i * 0.25, Vector3(0.2 * sin(i * 2.0), 0.04, 1.6 + i * 1.3), Color(1.0, 0.6, 0.28), 0.22)


func _make_laundry(root: Node3D) -> void:
	for x: float in [-4.2, 4.2]:
		_rod(root, 0.06, 2.6, Vector3(x, 1.3, 0), "#4a4038 r0.8")
		_box(root, Vector3(0.08, 0.08, 0.9), Vector3(x, 2.45, 0), "#4a4038 r0.8")
	var line: Array[Vector3] = []
	for i: int in 13:
		var x := -4.2 + i * 0.7
		line.append(Vector3(x, 2.45 - 0.16 * (1.0 - pow(x / 4.2, 2.0)), 0.25))
	_bar(root, line, 0.012, "#c8c0b0 r0.9")
	var cloth := ShaderMaterial.new()
	cloth.shader = preload("res://game/props/penthouse/model_cloth.gdshader")
	var shirt := SurfaceTool.new() # Hung by the hem, so the sleeves point down.
	shirt.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in [[Vector2(0.62, 0.95), Vector2(0, -0.475), 0.0], [Vector2(0.24, 0.6), Vector2(-0.42, -0.98), -0.3], [Vector2(0.24, 0.6), Vector2(0.42, -0.98), 0.3], [Vector2(0.24, 0.1), Vector2(0, -1.0), 0.0]]:
		var sheet := PlaneMesh.new()
		sheet.orientation = PlaneMesh.FACE_Z
		sheet.size = part[0]
		sheet.subdivide_depth = 6
		sheet.subdivide_width = 3
		shirt.append_from(Shapes.loose(sheet), 0, Transform3D(Basis(Vector3.BACK, part[2]), Vector3(part[1].x, part[1].y, 0)))
	var mesh := shirt.commit()
	mesh.surface_set_material(0, cloth)
	for i: int in 8:
		var x := -3.5 + i * 1.0
		_add(root, mesh, Vector3(x, 2.44 - 0.16 * (1.0 - pow(x / 4.2, 2.0)), 0.25))
	_box(root, Vector3(0.7, 0.35, 0.5), Vector3(2.9, 0.2, 0.9), "#8a6a40 r0.9")
	_rod(root, 0.09, 0.2, Vector3(-4.2, 2.72, 0), "#ffcf8a g5")
	_glow(root, 4.0, Vector3(-4.2, 2.72, 0.1), Color(1.0, 0.68, 0.36), 0.7)
	_glow(root, 7.0, Vector3(-1.5, 1.6, 0.4), Color(1.0, 0.68, 0.36), 0.12)


func _make_hotel(root: Node3D) -> void:
	var face := Lettering.font("neon")
	var points := 64
	for row: Array in [["HOTEL", 7.7], ["CHERE", 2.0]]:
		var word: String = row[0]
		var wide := face.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
		var step := 0.085
		var x := -wide * step / 2.0
		for i: int in word.length():
			var letter := TextMesh.new()
			letter.text = word[i]
			letter.font = face
			letter.font_size = points
			letter.pixel_size = step
			letter.depth = 0.25
			letter.curve_step = 2.0
			var advance := face.get_string_size(word[i], HORIZONTAL_ALIGNMENT_LEFT, -1, points).x * step
			var dead := word == "CHERE" and i == 0
			letter.material = Blocks.material("#3a2a28 r0.4" if dead else "#ff6a3c g3.2")
			_add(root, letter, Vector3(x + advance / 2.0, row[1] + 2.2, 0.35))
			if dead: # Now and then it tries.
				var again := letter.duplicate() as TextMesh
				again.material = Blocks.material("#ff6a3c g1.4")
				_letter = _add(root, again, Vector3(x + advance / 2.0, row[1] + 2.2, 0.37))
			x += advance
	var steel := "#2a2826 r0.7"
	for i: int in 7:
		var x := -9.0 + i * 3.0
		_bar(root, [Vector3(x, 0, 0), Vector3(x, 13.0, 0)], 0.1, steel)
		_bar(root, [Vector3(x, 0, -3.5), Vector3(x, 9.0, 0)], 0.07, steel)
	for y: float in [1.6, 6.8, 7.4, 12.6]:
		_bar(root, [Vector3(-9.4, y, 0), Vector3(9.4, y, 0)], 0.09, steel)
	_glow(root, 26.0, Vector3(0, 7.0, 0.8), Color(1.0, 0.3, 0.14), 0.3)


func _make_telescope(root: Node3D) -> void:
	var brass := "#c89a4c m0.7 r0.3 g0.06"
	for leg: int in 3:
		var way := Vector3(sin(leg * TAU / 3.0 + 0.5), 0, cos(leg * TAU / 3.0 + 0.5))
		_bar(root, [way * 0.6, Vector3.UP * 1.35 + way * 0.06], 0.03, "#5a3420 r0.5")
	_rod(root, 0.09, 0.18, Vector3(0, 1.42, 0), brass)
	var tube := Node3D.new()
	tube.position = Vector3(0, 1.6, 0)
	root.add_child(tube)
	# Its far end points exactly at whoever is looking.
	var target := Vector3(0, 326.0, -15.6) - (root.position + Vector3.UP * 1.6)
	tube.global_transform = Transform3D(Basis.looking_at(target), root.position + Vector3.UP * 1.6)
	for part: Array in [[0.085, 1.3, -0.1], [0.1, 0.12, -0.72], [0.045, 0.4, 0.7], [0.06, 0.05, 0.9], [0.092, 0.05, -0.2], [0.092, 0.05, 0.3]]:
		_rod(tube, part[0], part[1], Vector3(0, 0, part[2]), brass).rotation.x = PI / 2.0
	_rod(tube, 0.08, 0.02, Vector3(0, 0, -0.78), "#2a3a48 r0.05").rotation.x = PI / 2.0
	_glow(tube, 0.7, Vector3(0.02, 0.03, -0.82), Color(0.75, 0.85, 1.0), 0.8)
	_chair(root, Vector3(0.5, 0, -1.0), 0.2, "#4a2a18 r0.6")
	var table := Vector3(-0.95, 0, 0.1)
	_rod(root, 0.3, 0.04, table + Vector3.UP * 0.7, "#4a2a18 r0.5")
	_rod(root, 0.04, 0.7, table + Vector3.UP * 0.35, "#4a2a18 r0.5")
	_box(root, Vector3(0.3, 0.02, 0.22), table + Vector3(0.02, 0.73, 0.1), "#efe6d2 r0.9 g0.2", Vector3(0, 0.4, 0))
	_rod(root, 0.06, 0.16, table + Vector3(-0.12, 0.8, -0.08), "#ffcf8a g5")
	_glow(root, 1.8, table + Vector3(-0.12, 0.85, -0.05), Color(1.0, 0.68, 0.36), 0.6)


func _make_window(root: Node3D) -> void:
	_box(root, Vector3(2.5, 2.9, 0.06), Vector3(0, 0, 0.0), "#0c1014 r0.1")
	_lit = Node3D.new()
	root.add_child(_lit)
	_box(_lit, Vector3(2.4, 2.8, 0.02), Vector3(0, 0, 0.05), "#f0b468 g1.5")
	for side: float in [-1.0, 1.0]:
		_box(_lit, Vector3(0.45, 2.8, 0.03), Vector3(side * 0.98, 0, 0.07), "#c0703a g0.7")
	# A table lamp, and somebody's chair, turned to the glass.
	_box(_lit, Vector3(0.36, 0.3, 0.02), Vector3(0.42, -0.3, 0.08), "#fff0c8 g4")
	_box(_lit, Vector3(0.04, 0.6, 0.02), Vector3(0.42, -0.75, 0.08), "#2a1a10 r0.8")
	_box(_lit, Vector3(0.9, 0.05, 0.02), Vector3(0.42, -1.05, 0.08), "#2a1a10 r0.8")
	_add(_lit, Shapes.prism(PackedVector2Array([Vector2(-0.4, -1.4), Vector2(0.35, -1.4), Vector2(0.35, -0.75), Vector2(0.22, -0.72), Vector2(0.2, 0.02), Vector2(0.08, 0.15), Vector2(-0.16, 0.15), Vector2(-0.28, 0.02), Vector2(-0.3, -0.72), Vector2(-0.4, -0.75)]), 0.02, Blocks.material("#1c1210 r0.9")), Vector3(-0.32, 0, 0.09))
	_glow(_lit, 7.0, Vector3(0, 0, 0.3), Color(1.0, 0.66, 0.34), 0.4)
	for part: Array in [[Vector3(2.7, 0.12, 0.16), Vector3(0, 1.45, 0.08)], [Vector3(2.7, 0.14, 0.24), Vector3(0, -1.47, 0.1)], [Vector3(0.12, 2.9, 0.16), Vector3(-1.29, 0, 0.08)], [Vector3(0.12, 2.9, 0.16), Vector3(1.29, 0, 0.08)], [Vector3(0.06, 2.9, 0.12), Vector3(0, 0, 0.08)]]:
		_box(root, part[0], part[1], "#8a8478 r0.6")


func _make_ferry(root: Node3D) -> void:
	_ferry = root
	var hull := PackedVector2Array([Vector2(-4.5, -20), Vector2(-3, -24), Vector2(3, -24), Vector2(4.5, -20), Vector2(4.5, 20), Vector2(3, 24), Vector2(-3, 24), Vector2(-4.5, 20)])
	_add(root, Shapes.prism(hull, 2.6, Blocks.material("#1c3a34 r0.6")), Vector3(0, 1.2, 0), Vector3(PI / 2.0, 0, 0))
	_add(root, Shapes.prism(hull, 0.25, Blocks.material("#c8bca0 r0.7")), Vector3(0, 2.6, 0), Vector3(PI / 2.0, 0, 0))
	for deck: Array in [[4.3, 38.0, 8.0], [7.2, 32.0, 7.0]]:
		_box(root, Vector3(deck[2], 2.7, deck[1]), Vector3(0, deck[0], 0), "#d8ccb0 r0.8")
		_box(root, Vector3(deck[2] + 1.0, 0.2, deck[1] + 1.6), Vector3(0, deck[0] + 1.45, 0), "#c8bca0 r0.8")
		var pane := BoxMesh.new()
		pane.size = Vector3(deck[2] + 0.1, 1.1, 1.0)
		pane.material = Blocks.material("#ffc878 g3")
		var places: Array[Transform3D] = []
		for i: int in int(deck[1] / 1.7):
			places.append(Transform3D(Basis.IDENTITY, Vector3(0, deck[0] + 0.25, -deck[1] / 2.0 + 1.0 + i * 1.7)))
		PenthouseModelKit.many(root, pane, places)
	_box(root, Vector3(3.6, 2.2, 4.0), Vector3(0, 9.8, 9.0), "#d8ccb0 r0.8")
	_box(root, Vector3(3.7, 0.8, 4.1), Vector3(0, 10.1, 9.0), "#ffdca0 g1.5")
	_rod(root, 1.1, 5.0, Vector3(0, 11.2, -2.0), "#8a3c26 r0.7")
	_rod(root, 1.15, 0.9, Vector3(0, 13.4, -2.0), "#1c1c1c r0.7")
	_bar(root, [Vector3(0, 10, 13), Vector3(0, 18, 13)], 0.12, "#c8bca0 r0.8")
	_glow(root, 5.0, Vector3(0, 18, 13), Color(0.9, 0.95, 1.0), 1.0)
	_glow(root, 60.0, Vector3(0, 5.5, 0), Color(1.0, 0.64, 0.3), 0.2)
	var trail := PlaneMesh.new() # The windows again, on the water.
	trail.size = Vector2(9, 36)
	trail.material = Blocks.material("#c07830 g0.5 a0.22")
	_add(root, trail, Vector3(8.5, 0.15, 0))


func _make_carousel(root: Node3D) -> void:
	_rod(root, 7.6, 0.35, Vector3(0, 0.18, 0), "#6a6256 r0.9")
	_wheel = Node3D.new()
	root.add_child(_wheel)
	_rod(_wheel, 7.0, 0.3, Vector3(0, 0.5, 0), "#8a5a34 g0.25")
	for i: int in 12: # Mirrors around the middle.
		var turn := TAU * i / 12.0
		_box(_wheel, Vector3(0.95, 3.2, 0.08), Vector3(sin(turn) * 1.8, 2.3, cos(turn) * 1.8), "#ffd898 g1.1" if i % 2 == 0 else "#2f7a66 g0.5", Vector3(0, turn, 0))
	_rod(_wheel, 7.4, 0.7, Vector3(0, 4.4, 0), "#c8a050 g0.35")
	for i: int in 24: # A striped tent.
		var a := TAU * i / 24.0
		var tent := SurfaceTool.new()
		tent.begin(Mesh.PRIMITIVE_TRIANGLES)
		var corners: Array[Vector3] = [Vector3(sin(a) * 7.5, 4.7, cos(a) * 7.5), Vector3(sin(a + TAU / 24.0) * 7.5, 4.7, cos(a + TAU / 24.0) * 7.5), Vector3(0, 7.4, 0)]
		var normal := (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized()
		for j: int in [0, 2, 1]:
			tent.set_normal(normal)
			tent.add_vertex(corners[j])
		var mesh := tent.commit()
		mesh.surface_set_material(0, Blocks.material("#e8dcc0 g0.35" if i % 2 == 0 else "#a04028 g0.3"))
		_add(_wheel, mesh, Vector3.ZERO)
	_add(_wheel, Shapes.sphere(Vector3.ONE * 0.8, Blocks.material("#ffd080 g3"), 10), Vector3(0, 7.7, 0))
	var bulb := SphereMesh.new()
	bulb.radius = 0.12
	bulb.height = 0.24
	bulb.radial_segments = 6
	bulb.rings = 3
	bulb.material = Blocks.material("#ffe0a0 g8")
	var places: Array[Transform3D] = []
	for i: int in 48:
		places.append(Transform3D(Basis.IDENTITY, Vector3(sin(i * TAU / 48.0) * 7.5, 4.4 + 0.3 * (i % 2), cos(i * TAU / 48.0) * 7.5)))
	PenthouseModelKit.many(_wheel, bulb, places)
	var horse := PackedVector2Array([Vector2(-1.0, -0.9), Vector2(-0.8, -0.95), Vector2(-0.55, -0.25), Vector2(0.35, -0.25), Vector2(0.75, -0.75), Vector2(1.0, -0.65), Vector2(0.7, -0.1),
			Vector2(0.75, 0.3), Vector2(1.2, 0.55), Vector2(1.15, 0.75), Vector2(0.75, 1.0), Vector2(0.62, 0.95), Vector2(0.3, 0.35), Vector2(-0.7, 0.35), Vector2(-1.15, 0.0), Vector2(-1.0, -0.15), Vector2(-0.8, 0.05), Vector2(-0.8, -0.3)])
	for i: int in 12:
		var turn := TAU * i / 12.0
		var out := 5.6 if i % 2 == 0 else 3.9
		var mount := Node3D.new()
		mount.position = Vector3(sin(turn) * out, 1.5, cos(turn) * out)
		mount.rotation.y = turn
		_wheel.add_child(mount)
		_add(mount, Shapes.prism(horse, 0.42, Blocks.material(["#f0e6d0 g0.35", "#b87840 g0.3", "#d8c8a8 g0.35"][i % 3])), Vector3(0, 0.35, 0))
		_box(mount, Vector3(0.6, 0.12, 0.5), Vector3(-0.1, 0.74, 0), "#a03020 g0.4")
		_rod(_wheel, 0.05, 3.6, Vector3(sin(turn) * out, 2.4, cos(turn) * out), "#e0b050 g0.8")
		_horses.append(mount)
	_glow(root, 30.0, Vector3(0, 3.5, 0), Color(1.0, 0.68, 0.34), 0.28)


func _make_television(root: Node3D) -> void:
	root.scale = Vector3.ONE * 1.6
	_box(root, Vector3(3.0, 0.03, 2.6), Vector3(0, 0.02, 0), "#3a4a40 r0.95")
	# Seen from behind and above: the back of the chair, then the screen.
	var chair := Node3D.new()
	chair.position = Vector3(0.35, 0, 0.75)
	chair.rotation.y = 0.15
	root.add_child(chair)
	_box(chair, Vector3(0.95, 0.42, 0.85), Vector3(0, 0.25, 0), "#7a3a26 r0.9")
	_box(chair, Vector3(0.95, 0.95, 0.22), Vector3(0, 0.6, 0.4), "#7a3a26 r0.9")
	for side: float in [-1.0, 1.0]:
		_box(chair, Vector3(0.2, 0.62, 0.85), Vector3(side * 0.48, 0.35, 0), "#7a3a26 r0.9")
	_box(root, Vector3(1.2, 0.5, 0.5), Vector3(-0.25, 0.27, -0.95), "#4a2a18 r0.5")
	_box(root, Vector3(1.0, 0.8, 0.5), Vector3(-0.25, 0.93, -0.95), "#5a3420 r0.5")
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.6, 0.75, 1.0)
	glass.emission_enabled = true
	glass.emission = Color(0.6, 0.75, 1.0)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.78, 0.58, 0.03)
	mesh.material = glass
	_static = _add(root, mesh, Vector3(-0.3, 0.95, -0.69))
	for side: float in [-1.0, 1.0]:
		_bar(root, [Vector3(-0.25, 1.33, -0.95), Vector3(-0.25 + side * 0.35, 1.95, -1.0)], 0.012, "#c0c0c0 m1 r0.3")
	_glow(root, 3.6, Vector3(-0.3, 0.95, -0.55), Color(0.45, 0.62, 1.0), 0.45)
	_rod(root, 0.2, 0.03, Vector3(1.15, 0.5, 0.5), "#4a2a18 r0.5")
	_rod(root, 0.03, 0.5, Vector3(1.15, 0.25, 0.5), "#4a2a18 r0.5")
	_rod(root, 0.04, 0.13, Vector3(1.15, 0.58, 0.5), "#d8e0e0 r0.1 g0.2")


func _make_clock(root: Node3D) -> void:
	var stone := "#8a8068 r0.9"
	_box(root, Vector3(6.6, 1.2, 6.6), Vector3(0, 0.6, 0), stone)
	_box(root, Vector3(5.6, 8.4, 5.6), Vector3(0, 5.2, 0), stone)
	_box(root, Vector3(6.2, 0.5, 6.2), Vector3(0, 9.6, 0), stone)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_box(root, Vector3(1.0, 9.0, 1.0), Vector3(x * 2.6, 5.2, z * 2.6), "#978c72 r0.9")
	_rod(root, 4.0, 3.6, Vector3(0, 11.6, 0), "#3f6a5c m0.4 r0.5", 0.1).rotation.y = PI / 4.0
	_rod(root, 0.08, 2.4, Vector3(0, 14.2, 0), "#c89a4c m0.8 r0.3")
	for side: int in 4:
		var face := Node3D.new()
		face.rotation.y = side * PI / 2.0
		root.add_child(face)
		_rod(face, 2.2, 0.2, Vector3(0, 6.4, 2.82), "#6a5428 m0.6 r0.4").rotation.x = PI / 2.0
		_rod(face, 2.0, 0.2, Vector3(0, 6.4, 2.86), "#fff0cc g1.3").rotation.x = PI / 2.0
		for hour: int in 12:
			var turn := TAU * hour / 12.0
			_box(face, Vector3(0.12, 0.45 if hour % 3 == 0 else 0.28, 0.04), Vector3(sin(turn) * 1.66, 6.4 + cos(turn) * 1.66, 2.98), "#1c1814 r0.7", Vector3(0, 0, -turn))
		for hand: Array in [[1.0, 0.2, TAU * (9.0 + 40.0 / 60.0) / 12.0], [1.6, 0.13, TAU * 40.0 / 60.0]]:
			var turn: float = hand[2]
			_box(face, Vector3(hand[1], hand[0], 0.05), Vector3(sin(turn) * hand[0] * 0.42, 6.4 + cos(turn) * hand[0] * 0.42, 3.02), "#1c1814 r0.7", Vector3(0, 0, -turn))
	_glow(root, 12.0, Vector3(0, 6.4, 3.6), Color(1.0, 0.85, 0.6), 0.3)
