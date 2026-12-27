class_name LabTalksKit
## What the interview room, the observation room and the canteen share: printed
## labels from one sheet, joined meshes, tape reels and a few turned shapes.

const PRINTS := "res://data/secret_lab/talks_prints.json"
const MODELS := "res://art/models/lab_talks/lab_talks.glb" # From tools/secret_lab/talks_models.py
const WORDS := "res://data/secret_lab/talks_interview.json"
const SHEET := "lab_talks_prints"

const IVORY := "lab_ivory"
const SAND := "#b7a27c r0.45"
const STONE := "#8d8b80 r0.55"
const ALUMINUM := "lab_aluminum"
const STEEL := "lab_steel"
const DARK := "lab_black"
const BAKELITE := "#17130f r0.35"
const RUBBER := "#1a1a1b r0.9"
const CHINA := "#e9e4d4 r0.25"
const GLASS := "#d5e2e0 r0.05 a0.2"

static var _prints: Dictionary = {}
static var _words: Dictionary = {}


## The interview's questions and the tapes, from data/secret_lab/talks_interview.json.
static func words() -> Dictionary:
	if _words.is_empty():
		_words = Building.read_json(WORDS)
	return _words


## A sculpted part, for what moves or is worked by a script.
static func model(parent: Node3D, thing: String, place := Vector3.ZERO) -> Node3D:
	return MadeModel.add(parent, MODELS, thing, place)


## The same as one mesh, to join with others or draw many times.
static func model_mesh(thing: String) -> ArrayMesh:
	var made := Node3D.new()
	MadeModel.add(made, MODELS, thing)
	var parts: Array = []
	for node: Node in made.get_child(0).get_children():
		parts.append([(node as MeshInstance3D).mesh, Vector3.ZERO])
	made.free()
	return join(parts)


static func player(near: Node) -> Player:
	return near.get_tree().get_first_node_in_group(&"player") as Player if near.is_inside_tree() else null


## How far away the player is, or very far if there is none.
static func distance(from: Node3D) -> float:
	var who := player(from)
	return who.global_position.distance_to(from.global_position) if who != null else INF


static func at(x: float, y: float, z: float, turn := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), Vector3(x, y, z))


## Something printed, by its name on the sheet, standing up and facing +Z.
static func printed(id: String, height: float) -> ArrayMesh:
	if _prints.is_empty():
		_prints = Building.read_json(PRINTS)
	var place: Array = _prints.places[id]
	var sheet := Vector2(_prints.size[0], _prints.size[1])
	var from := Vector2(place[0], place[1]) / sheet
	var to := from + Vector2(place[2], place[3]) / sheet
	var half := Vector2(height * float(place[2]) / float(place[3]), height) / 2.0
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-half.x, half.y, 0), Vector3(half.x, half.y, 0), Vector3(half.x, -half.y, 0), Vector3(-half.x, -half.y, 0)])
	surface[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	surface[Mesh.ARRAY_TEX_UV] = PackedVector2Array([from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)])
	surface[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	mesh.surface_set_material(0, Blocks.material(SHEET))
	Shapes.know(mesh, surface)
	return mesh


## The middle of something printed, cut out round.
static func printed_round(id: String, across: float, sides := 32) -> ArrayMesh:
	if _prints.is_empty():
		_prints = Building.read_json(PRINTS)
	var place: Array = _prints.places[id]
	var sheet := Vector2(_prints.size[0], _prints.size[1])
	var middle := Vector2(place[0] + place[2] / 2.0, place[1] + place[3] / 2.0)
	var points := PackedVector3Array([Vector3.ZERO])
	var normals := PackedVector3Array([Vector3.BACK])
	var spots := PackedVector2Array([middle / sheet])
	var order := PackedInt32Array()
	for i: int in sides:
		var way := Vector2.from_angle(TAU * i / sides)
		points.append(Vector3(way.x, way.y, 0) * across / 2.0)
		normals.append(Vector3.BACK)
		spots.append((middle + Vector2(way.x, -way.y) * (minf(place[2], place[3]) / 2.0 - 1.0)) / sheet)
		order.append_array(PackedInt32Array([0, 1 + (i + 1) % sides, 1 + i]))
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_NORMAL] = normals
	surface[Mesh.ARRAY_TEX_UV] = spots
	surface[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	mesh.surface_set_material(0, Blocks.material(SHEET))
	Shapes.know(mesh, surface)
	return mesh


static func width_of(id: String, height: float) -> float:
	return printed(id, height).get_aabb().size.x


## Small parts as one mesh, a surface for each material: [[mesh, place], ...]. The
## place is a Transform3D or a Vector3.
static func join(parts: Array) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for entry: Array in parts:
		var mesh := entry[0] as Mesh
		var place: Transform3D = entry[1] if entry[1] is Transform3D else Transform3D(Basis.IDENTITY, entry[1] as Vector3)
		for surface: int in mesh.get_surface_count():
			var material := mesh.surface_get_material(surface)
			if not tools.has(material):
				tools[material] = SurfaceTool.new()
				tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[material].set_material(material)
			var arrays := Shapes.arrays_of(mesh, surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var spots: Variant = arrays[Mesh.ARRAY_TEX_UV] if material == Blocks.material(SHEET) else null
			var order: Variant = arrays[Mesh.ARRAY_INDEX]
			var colors: Variant = arrays[Mesh.ARRAY_COLOR] # Only models have them.
			var tool := tools[material]
			for i: int in (order as PackedInt32Array).size() if order != null else points.size():
				var point: int = (order as PackedInt32Array)[i] if order != null else i
				if colors != null:
					tool.set_color((colors as PackedColorArray)[point])
				tool.set_normal((place.basis * normals[point]).normalized())
				tool.set_uv((spots as PackedVector2Array)[point] if spots != null else Vector2.ZERO)
				tool.add_vertex(place * points[point])
	var made := ArrayMesh.new()
	for material: Material in tools:
		tools[material].index()
		tools[material].commit(made)
	return made


static func box(size: Vector3, material: String) -> Mesh:
	return Blocks.box_mesh(size, material)


## A box whose edges are cut off and shaded round. Blocks' own takes 300 triangles and
## this takes 44, which is plenty for things that fit in a hand.
static func soft(size: Vector3, radius: float, material: String) -> Mesh:
	var key := [&"lab_talks_soft", size, radius]
	var arrays := Shapes.kept(key)
	if arrays.is_empty():
		arrays = _soft_arrays(size, minf(radius, size[size.min_axis_index()] * 0.45))
		Shapes.keep(key, arrays)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, Blocks.material(material))
	Shapes.know(mesh, arrays)
	return mesh


static func _soft_arrays(size: Vector3, radius: float) -> Array:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var order := PackedInt32Array()
	# Three points to each corner, one for each face that meets there.
	for corner: int in 8:
		var way := Vector3(1.0 if corner & 1 else -1.0, 1.0 if corner & 2 else -1.0, 1.0 if corner & 4 else -1.0)
		for axis: int in 3:
			var point := way * (size / 2.0 - Vector3.ONE * radius)
			point[axis] = way[axis] * size[axis] / 2.0
			var normal := Vector3.ZERO
			normal[axis] = way[axis]
			points.append(point)
			normals.append(normal)
		_face(order, points, [corner * 3, corner * 3 + 1, corner * 3 + 2])
	for axis: int in 3:
		var a := 1 << ((axis + 1) % 3)
		var b := 1 << ((axis + 2) % 3)
		for side: int in [0, 1 << axis]:
			_face(order, points, [side * 3 + axis, (side | a) * 3 + axis, (side | a | b) * 3 + axis, (side | b) * 3 + axis])
		for edge: int in [0, a, b, a | b]: # The edges that run along this axis.
			var one := (axis + 1) % 3
			var two := (axis + 2) % 3
			_face(order, points, [edge * 3 + one, edge * 3 + two, (edge | (1 << axis)) * 3 + two, (edge | (1 << axis)) * 3 + one])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = order
	return arrays


## Adds a flat face seen from outside a shape around the origin.
static func _face(order: PackedInt32Array, points: PackedVector3Array, ring: Array) -> void:
	var normal := (points[ring[1]] - points[ring[0]]).cross(points[ring[2]] - points[ring[0]])
	if normal.dot(points[ring[0]] + points[ring[2]]) > 0.0: # Front faces wind clockwise.
		ring.reverse()
	for i: int in range(1, ring.size() - 1):
		order.append_array(PackedInt32Array([ring[0], ring[i], ring[i + 1]]))


static func pipe(across: float, height: float, material: String, sides := 16) -> Mesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = across / 2.0
	mesh.bottom_radius = across / 2.0
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 0
	mesh.material = Blocks.material(material)
	return mesh


static func lathe(points: Array, material: String, sides := 20) -> Mesh:
	var outline := PackedVector2Array()
	for point: Array in points:
		outline.append(Vector2(point[0], point[1]))
	return Shapes.lathe(outline, Blocks.material(material), sides)


static func tube(path: Array[Vector3], radius: float, material: String, sides := 8) -> Mesh:
	return Shapes.tube(PackedVector3Array(path), radius, Blocks.material(material), sides)


static func ball(size: Vector3, material: String, sides := 14) -> Mesh:
	return Shapes.sphere(size, Blocks.material(material), sides)


## A seven-inch reel lying flat, with its three windows and `full` of tape.
static func reel(full := 0.8, radius := 0.088) -> ArrayMesh:
	var parts: Array = [
		[pipe(0.03, 0.016, ALUMINUM), Vector3(0, 0.008, 0)],
		[pipe(lerpf(0.05, radius * 2.0 - 0.012, full), 0.007, "#4a2c1c r0.35"), Vector3(0, 0.007, 0)],
		[pipe(radius * 2.0, 0.0014, "#cfd0ca r0.3 m0.5", 28), Vector3(0, 0.0025, 0)],
	]
	for i: int in 3: # The top flange is three spokes and a rim, so that turning shows.
		var way := TAU * i / 3.0
		parts.append([box(Vector3(0.026, 0.0014, radius - 0.01), "#dcdcd4 r0.3 m0.5"), Transform3D(Basis(Vector3.UP, way), Vector3(sin(way), 0, cos(way)) * radius * 0.5 + Vector3.UP * 0.012)])
	parts.append([lathe([[radius - 0.012, 0.0113], [radius, 0.0113], [radius, 0.0127], [radius - 0.012, 0.0127]], "#dcdcd4 r0.3 m0.5", 28), Vector3.ZERO])
	return join(parts)


## A round knob with a white line, facing +Z.
static func knob(across: float) -> ArrayMesh:
	return join([[pipe(across, 0.014, BAKELITE), at(0, 0, 0.007, Vector3(PI / 2.0, 0, 0))],
		[pipe(across * 1.25, 0.004, BAKELITE), at(0, 0, 0.002, Vector3(PI / 2.0, 0, 0))],
		[box(Vector3(0.002, across * 0.42, 0.001), "#eeeade r0.6"), at(0, across * 0.24, 0.0145)]])


## A bat-handled toggle switch's lever, pivoting at the origin, facing +Z.
static func lever() -> ArrayMesh:
	return join([[tube([Vector3.ZERO, Vector3(0, 0, 0.026)], 0.003, "chrome", 8), Transform3D.IDENTITY], [ball(Vector3.ONE * 0.01, "chrome", 8), Vector3(0, 0, 0.027)]])
