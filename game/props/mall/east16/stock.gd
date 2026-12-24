extends RefCounted
## Draws many small things that differ only in their pictures as one mesh:
## books, posters, boxes and clock faces. The pictures are painted by
## tools/mall/east16_art.py.

const SHEETS := "res://data/mall_east16_sheets.json"
const ART := "res://art/textures/mall_east16/%s.webp"
const SHADER := preload("res://game/props/mall/east16/stock.gdshader")

static var _places: Dictionary = {}
static var _paints: Dictionary[String, ShaderMaterial] = {}
static var _meshes: Dictionary[bool, ArrayMesh] = {}
static var _plain: BoxMesh

var _sheet := ""
var _where: Array[Transform3D] = []
var _edges: Array[Color] = []
var _cells: Array[Color] = []


func _init(sheet: String) -> void:
	_sheet = sheet


## Adds one, facing +Z of `turn`, around `at`. Without an `edge` color the sides
## match the picture. Returns its number.
func put(picture: String, size: Vector3, at: Vector3, turn := Basis.IDENTITY, edge := Color(1, 1, 1, 1)) -> int:
	if _places.is_empty():
		_places = Building.read_json(SHEETS)
	var cell: Array = _places[_sheet][picture]
	_where.append(Transform3D(turn * Basis.from_scale(size), at))
	var tone := edge.srgb_to_linear()
	tone.a = 1.0 if edge == Color(1, 1, 1, 1) else 0.0
	_edges.append(tone)
	_cells.append(Color(cell[0], cell[1], cell[2], cell[3]))
	return _where.size() - 1


func done(parent: Node3D, round_ones := false) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = _shape(round_ones)
	many.instance_count = _where.size()
	for i: int in _where.size():
		many.set_instance_transform(i, _where[i])
		many.set_instance_color(i, _edges[i])
		many.set_instance_custom_data(i, _cells[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = _paint(_sheet)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node


## Plain colored boxes as one mesh: frames, clock hands, paper slips.
static func boxes(parent: Node3D, where: Array[Transform3D], colors: Array[Color]) -> MultiMeshInstance3D:
	if _plain == null:
		_plain = BoxMesh.new()
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		paint.roughness = 0.5
		_plain.material = paint
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = _plain
	many.instance_count = where.size()
	for i: int in where.size():
		many.set_instance_transform(i, where[i])
		many.set_instance_color(i, colors[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node


## A box that can be joined with lathes and tubes. A BoxMesh can't: it has an
## index, and joining it to meshes without one loses them.
static func block(size: Vector3) -> ArrayMesh:
	var half := size / 2.0
	return Shapes.prism(PackedVector2Array([Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)]), size.z, null)


static func near(from: Node3D, meters: float) -> bool:
	var camera := from.get_viewport().get_camera_3d()
	return camera != null and camera.global_position.distance_to(from.global_position) < meters


## True if a point is within `degrees` of the middle of the view.
static func watched(from: Node3D, point: Vector3, degrees := 32.0, meters := 9.0) -> bool:
	var camera := from.get_viewport().get_camera_3d()
	if camera == null:
		return false
	var way := point - camera.global_position
	return way.length() < meters and (-camera.global_basis.z).angle_to(way) < deg_to_rad(degrees)


static func _paint(sheet: String) -> ShaderMaterial:
	if not _paints.has(sheet):
		var paint := ShaderMaterial.new()
		paint.shader = SHADER
		paint.set_shader_parameter(&"sheet", load(ART % sheet))
		_paints[sheet] = paint
	return _paints[sheet]


## A box or a disc one meter each way, whose front shows a whole picture.
static func _shape(round_one: bool) -> ArrayMesh:
	if _meshes.has(round_one):
		return _meshes[round_one]
	var from: PrimitiveMesh
	if round_one:
		var disc := CylinderMesh.new()
		disc.top_radius = 0.5
		disc.bottom_radius = 0.5
		disc.height = 1.0
		disc.radial_segments = 36
		disc.rings = 0
		from = disc
	else:
		from = BoxMesh.new()
	var arrays := from.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var marks := PackedVector2Array()
	for i: int in points.size():
		if round_one: # Lay it on its back, facing +Z.
			points[i] = Vector3(points[i].x, -points[i].z, points[i].y)
			normals[i] = Vector3(normals[i].x, -normals[i].z, normals[i].y)
		marks.append(Vector2(points[i].x + 0.5, 0.5 - points[i].y))
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = marks
	arrays[Mesh.ARRAY_TANGENT] = null
	arrays[Mesh.ARRAY_TEX_UV2] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_meshes[round_one] = mesh
	return mesh
