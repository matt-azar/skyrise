class_name PierThrowingMesh
## Builds one mesh, drawn in one go, from many shapes in flat paint, or from cut-outs of the
## painted sheets that tools/assets/pier_throwing.py makes.

const SHEET := 2048.0
## Where each picture is on art/textures/pier_throwing/paint.jpg, in dots.
const PAINT: Dictionary[String, Rect2] = {
	"gallery": Rect2(0, 0, 2048, 320),
	"bottles": Rect2(0, 320, 1024, 280),
	"rings": Rect2(1024, 320, 1024, 280),
	"darts": Rect2(0, 600, 1024, 280),
	"more": Rect2(1024, 600, 1024, 280),
	"scores": Rect2(0, 880, 400, 400),
	"bottle_rules": Rect2(400, 880, 300, 400),
	"ring_rules": Rect2(700, 880, 300, 400),
	"dart_rules": Rect2(1000, 880, 300, 400),
	"duck_rules": Rect2(1300, 880, 300, 400),
	"slate": Rect2(1600, 880, 448, 200),
	"tally": Rect2(1600, 1080, 448, 200),
	"duck": Rect2(0, 1280, 512, 340),
	"star": Rect2(512, 1280, 400, 400),
	"plate": Rect2(912, 1280, 400, 400),
	"tag_1": Rect2(1312, 1280, 128, 128),
	"tag_2": Rect2(1440, 1280, 128, 128),
	"tag_3": Rect2(1568, 1280, 128, 128),
	"tag_5": Rect2(1696, 1280, 128, 128),
	"rifle_1": Rect2(1320, 1428, 152, 112),
	"rifle_2": Rect2(1488, 1428, 152, 112),
	"rifle_3": Rect2(1656, 1428, 152, 112),
	"striker": Rect2(0, 1700, 1024, 340),
	"leo": Rect2(1024, 1700, 1024, 340),
	"rust": Rect2(1900, 1430, 60, 60),
}
## The duck's outline on its picture, in dots.
const DUCK: Array[Vector2] = [
	Vector2(14, 150), Vector2(40, 118), Vector2(72, 108), Vector2(92, 116), Vector2(100, 84), Vector2(128, 54), Vector2(166, 46),
	Vector2(200, 62), Vector2(216, 94), Vector2(212, 128), Vector2(238, 150), Vector2(300, 150), Vector2(366, 138), Vector2(430, 108),
	Vector2(478, 74), Vector2(494, 88), Vector2(478, 150), Vector2(448, 212), Vector2(400, 262), Vector2(330, 292), Vector2(240, 298),
	Vector2(166, 280), Vector2(118, 240), Vector2(104, 196), Vector2(112, 158), Vector2(84, 152), Vector2(46, 160), Vector2(22, 164),
]

static var _paints: Dictionary[String, StandardMaterial3D] = {}

var _tool := SurfaceTool.new()


func _init() -> void:
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)


## Adds a shape in one color.
func add(shape: Mesh, color: String, at := Vector3.ZERO, turn := Vector3.ZERO, size := Vector3.ONE) -> PierThrowingMesh:
	var arrays := shape.surface_get_arrays(0)
	for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		arrays[extra] = null
	var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var colors := PackedColorArray()
	colors.resize(count)
	colors.fill(Color(color))
	arrays[Mesh.ARRAY_COLOR] = colors
	if arrays[Mesh.ARRAY_INDEX] == null:
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range(count))
	var plain := ArrayMesh.new()
	plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var way := Basis.from_euler(turn * (PI / 180.0)).scaled_local(size)
	_tool.append_from(Shapes.loose(plain), 0, Transform3D(way, at))
	return self


func box(size: Vector3, color: String, at := Vector3.ZERO, turn := Vector3.ZERO) -> PierThrowingMesh:
	var shape := BoxMesh.new()
	shape.size = size
	return add(shape, color, at, turn)


func rod(radius: float, height: float, color: String, at := Vector3.ZERO, turn := Vector3.ZERO, sides := 12) -> PierThrowingMesh:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = height
	shape.radial_segments = sides
	shape.rings = 0
	return add(shape, color, at, turn)


func ball(size: Vector3, color: String, at := Vector3.ZERO, sides := 12) -> PierThrowingMesh:
	var outline := PackedVector2Array()
	var steps := maxi(sides / 2, 5)
	for i: int in steps + 1:
		var angle := PI * i / steps - PI / 2.0
		outline.append(Vector2(maxf(cos(angle), 0.0) * size.x, sin(angle) * size.y) / 2.0)
	return add(Shapes.lathe(outline, null, sides, Vector2(1, size.z / size.x)), color, at)


func done(rough := 0.75, metal := 0.0) -> ArrayMesh:
	_tool.set_material(paint(rough, metal))
	return _tool.commit()


## Paint whose color comes from the mesh or the instance.
static func paint(rough: float, metal := 0.0) -> StandardMaterial3D:
	var id := "%.2f %.2f" % [rough, metal]
	if not _paints.has(id):
		var made := StandardMaterial3D.new()
		made.vertex_color_use_as_albedo = true
		made.vertex_color_is_srgb = true
		made.roughness = rough
		made.metallic = metal
		_paints[id] = made
	return _paints[id]


## The painted sheet with this name, as a material.
static func sheet(id := "paint", glow := 0.0) -> StandardMaterial3D:
	var key := id + str(glow)
	if not _paints.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load("res://art/textures/pier_throwing/%s.jpg" % id) as Texture2D
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		made.roughness = 0.8
		if glow > 0.0: # Stands in for the lamps over a picture that is lit from inside its stall.
			made.emission_enabled = true
			made.emission_texture = made.albedo_texture
			made.emission_energy_multiplier = glow
		_paints[key] = made
	return _paints[key]


## A picture from the sheet cut out along an outline given in its dots. It is `wide` across, or its mirror
## image if that is negative. It stands on the middle of its bottom edge facing +Z, and its back is rust.
func cut_out(picture: String, outline: Array[Vector2], wide: float, at := Transform3D.IDENTITY, thick := 0.004, foot := 0.0) -> PierThrowingMesh:
	var area := PAINT[picture]
	var scale := absf(wide) / area.size.x
	var flat := PackedVector2Array()
	for dot: Vector2 in outline:
		flat.append(Vector2((dot.x - area.size.x / 2.0) * scale * signf(wide), (area.size.y - dot.y) * scale - foot))
	var rust := PAINT["rust"].get_center() / SHEET
	var triangles := Geometry2D.triangulate_polygon(flat)
	for side: int in 2:
		var normal := at.basis * Vector3(0, 0, 1 if side == 0 else -1)
		for i: int in range(0, triangles.size(), 3):
			var corners: Array[int] = [triangles[i], triangles[i + 1], triangles[i + 2]]
			var turned := (flat[corners[1]] - flat[corners[0]]).cross(flat[corners[2]] - flat[corners[0]]) > 0.0
			if turned == (side == 0): # Front faces wind clockwise.
				corners.reverse()
			for corner: int in corners:
				_tool.set_normal(normal)
				_tool.set_uv((area.position + outline[corner]) / SHEET if side == 0 else rust)
				_tool.add_vertex(at * Vector3(flat[corner].x, flat[corner].y, thick / 2.0 if side == 0 else -thick / 2.0))
	return self


## A whole picture from the sheet as a flat board, centred on its place and facing +Z.
func picture(id: String, size: Vector2, at: Transform3D) -> PierThrowingMesh:
	return _board(Rect2(PAINT[id].position / SHEET, PAINT[id].size / SHEET), size, at)


## A board with all of its own picture on it, for `sheet("lake")`.
func whole(size: Vector2, at: Transform3D) -> PierThrowingMesh:
	return _board(Rect2(0, 0, 1, 1), size, at)


func _board(uv: Rect2, size: Vector2, at: Transform3D) -> PierThrowingMesh:
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		_tool.set_normal(at.basis.z)
		_tool.set_uv(uv.position + uv.size * corner)
		_tool.add_vertex(at * Vector3((corner.x - 0.5) * size.x, (0.5 - corner.y) * size.y, 0))
	return self


func painted(material: Material) -> ArrayMesh:
	_tool.set_material(material)
	return _tool.commit()


static func many(parent: Node3D, mesh: Mesh, count: int, colored := false) -> MultiMeshInstance3D:
	var made := MultiMeshInstance3D.new()
	made.multimesh = MultiMesh.new()
	made.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	made.multimesh.use_colors = colored
	made.multimesh.mesh = mesh
	made.multimesh.instance_count = count
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(made)
	return made
