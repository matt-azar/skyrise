class_name CasinoKenoHorse
extends Node3D
## A little painted tin horse with its jockey, at full gallop toward +X, on the pin that
## carries it along its slot. All of it is one mesh, painted by corner.

const LONG := 0.2 # Nose to tail.
const COATS: Array[Color] = [Color("5a3018"), Color("8c4a22"), Color("2a211d"), Color("b98a4e"), Color("8d8a86"), Color("e3dccb"), Color("6b2a1a"), Color("2f6f73")]
const COAT_NAMES: Array[String] = ["bay", "chestnut", "black", "dun", "gray", "white", "blood bay", "turquoise"]
const SILKS: Array[Color] = [Color("c22a22"), Color("f0ead8"), Color("2350a8"), Color("eec02e"), Color("2b8a45"), Color("1c1a1e"), Color("e2701f"), Color("e58ba6"), Color("35b0a6"), Color("6b2f86")]
const SILK_NAMES: Array[String] = ["red", "white", "blue", "yellow", "green", "black", "orange", "pink", "turquoise", "purple"]
const GRAY := {"coat": 4, "silks": -1, "cap": -1}

static var _paint: StandardMaterial3D
static var _parts: Array[Array] = [] # Surface arrays and what they are painted with.

var number := 1
var look: Dictionary = {}

var _mesh: MeshInstance3D


static func usual(which: int) -> Dictionary:
	return {"coat": [1, 0, 3, 2, 0, 5, 6, 4][which], "silks": which, "cap": [1, 0, 3, 5, 3, 6, 1, 1][which]}


func _init(which := 1) -> void:
	number = which


func _ready() -> void:
	_mesh = MeshInstance3D.new()
	_mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(_mesh)
	var plate := Label3D.new() # On the saddlecloth, on the side toward the rail.
	plate.text = str(number)
	plate.font = Lettering.font("bold")
	plate.font_size = 48
	plate.outline_size = 14
	plate.pixel_size = 0.034 / 48
	plate.position = Vector3(-0.0155, 0.093, 0.0256)
	plate.modulate = Color("fff6df")
	plate.outline_modulate = Color("1a1613")
	plate.double_sided = false
	add_child(plate)
	dress(look if not look.is_empty() else usual(number - 1))


func dress(new_look: Dictionary) -> void:
	look = new_look
	if _mesh == null:
		return
	if _parts.is_empty():
		_parts = _build()
	var coat := COATS[clampi(int(look.coat), 0, COATS.size() - 1)]
	var bare := Color("77746f") # Undercoat, before anybody chose a color.
	var silks := SILKS[int(look.silks)] if int(look.silks) >= 0 else bare
	var cap := SILKS[int(look.cap)] if int(look.cap) >= 0 else bare
	var paints := {"coat": coat, "dark": coat.darkened(0.55), "silks": silks, "cap": cap, "white": Color("f2ecdc") if int(look.silks) >= 0 else bare, "skin": Color("c99170"), "brass": Color("b88a3a")}
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indexes := PackedInt32Array()
	for one: Array in _parts:
		var from := points.size()
		points.append_array(one[0])
		normals.append_array(one[1])
		var tint: Color = paints[one[3]]
		for i: int in (one[0] as PackedVector3Array).size():
			colors.append(tint)
		for i: int in (one[2] as PackedInt32Array):
			indexes.append(from + i)
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_NORMAL] = normals
	surface[Mesh.ARRAY_COLOR] = colors
	surface[Mesh.ARRAY_INDEX] = indexes
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.vertex_color_use_as_albedo = true
		_paint.vertex_color_is_srgb = true
		_paint.roughness = 0.35
	made.surface_set_material(0, _paint)
	_mesh.mesh = made


## Its parts, in metres.
static func _build() -> Array[Array]:
	var made: Array[Array] = []
	var bar := func(path: Array, radius: float, paint: String) -> void:
		_add(made, Shapes.tube(PackedVector3Array(path), radius, null, 7), Transform3D.IDENTITY, paint)
	var lump := func(size: Vector3, at: Vector3, tilt: float, paint: String) -> void:
		_add(made, Shapes.sphere(size, null, 12), Transform3D(Basis(Vector3.BACK, tilt), at), paint)
	lump.call(Vector3(0.66, 0.31, 0.25), Vector3(0, 0.64, 0), 0.04, "coat")
	lump.call(Vector3(0.3, 0.33, 0.27), Vector3(-0.2, 0.66, 0), 0.0, "coat")
	lump.call(Vector3(0.28, 0.32, 0.24), Vector3(0.21, 0.66, 0), 0.0, "coat")
	bar.call([Vector3(0.2, 0.7, 0), Vector3(0.36, 0.86, 0), Vector3(0.5, 0.97, 0)], 0.075, "coat")
	lump.call(Vector3(0.3, 0.135, 0.12), Vector3(0.6, 0.94, 0), -0.42, "coat")
	lump.call(Vector3(0.09, 0.09, 0.09), Vector3(0.7, 0.885, 0), 0.0, "dark")
	for side: float in [-1.0, 1.0]:
		bar.call([Vector3(0.49, 0.99, 0.035 * side), Vector3(0.475, 1.07, 0.04 * side)], 0.018, "coat")
		var ahead := 0.07 * side
		bar.call([Vector3(0.24, 0.6, 0.07 * side), Vector3(0.42 + ahead, 0.46, 0.07 * side), Vector3(0.6 + ahead, 0.34, 0.07 * side)], 0.034, "coat")
		bar.call([Vector3(0.6 + ahead, 0.34, 0.07 * side), Vector3(0.7 + ahead, 0.27, 0.07 * side)], 0.032, "dark")
		bar.call([Vector3(-0.24, 0.6, 0.07 * side), Vector3(-0.38 - ahead, 0.42, 0.07 * side), Vector3(-0.58 - ahead, 0.3, 0.07 * side)], 0.038, "coat")
		bar.call([Vector3(-0.58 - ahead, 0.3, 0.07 * side), Vector3(-0.68 - ahead, 0.24, 0.07 * side)], 0.032, "dark")
		bar.call([Vector3(0.0, 0.86, 0.09 * side), Vector3(0.12, 0.74, 0.14 * side), Vector3(-0.02, 0.6, 0.14 * side)], 0.032, "white")
		bar.call([Vector3(0.1, 1.06, 0.07 * side), Vector3(0.2, 0.96, 0.08 * side), Vector3(0.32, 0.93, 0.03 * side)], 0.028, "silks")
	bar.call([Vector3(0.14, 0.82, 0), Vector3(0.32, 0.95, 0), Vector3(0.46, 1.07, 0)], 0.034, "dark")
	bar.call([Vector3(-0.32, 0.74, 0), Vector3(-0.46, 0.76, 0), Vector3(-0.62, 0.66, 0), Vector3(-0.74, 0.52, 0)], 0.038, "dark")
	_add(made, Blocks.rounded_mesh(Vector3(0.3, 0.26, 0.29), 0.02, "#ffffff"), Transform3D(Basis.IDENTITY, Vector3(-0.07, 0.7, 0)), "silks")
	bar.call([Vector3(-0.08, 0.87, 0), Vector3(0.02, 1.0, 0), Vector3(0.14, 1.09, 0)], 0.082, "silks")
	lump.call(Vector3(0.13, 0.14, 0.12), Vector3(0.235, 1.15, 0), 0.0, "skin")
	lump.call(Vector3(0.18, 0.12, 0.16), Vector3(0.23, 1.2, 0), -0.15, "cap")
	bar.call([Vector3(0, 0, 0), Vector3(0, 0.55, 0)], 0.022, "brass")
	return made


static func _add(made: Array[Array], mesh: Mesh, place: Transform3D, paint: String) -> void:
	var size := LONG / 1.5
	var from := Shapes.arrays_of(mesh)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	for point: Vector3 in from[Mesh.ARRAY_VERTEX]:
		points.append(place * point * size)
	for normal: Vector3 in from[Mesh.ARRAY_NORMAL]:
		normals.append(place.basis * normal)
	var indexes: PackedInt32Array = from[Mesh.ARRAY_INDEX] if from[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
	made.append([points, normals, indexes, paint])


## Lets go of what was kept, so that nothing is left when the game ends.
static func forget() -> void:
	_paint = null
	_parts.clear()
