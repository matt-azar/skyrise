class_name ModelKit
## Builds one mesh out of many small painted shapes. Paint is kept in the corners
## of the mesh, so a model of any number of colors is drawn in a few calls.
##
## Every shape is placed by its middle, except `lathe`, which stands on its spot.
## Angles are in degrees. `place` moves everything added after it.

enum Look {MATTE, GLOSS, METAL, GLOW, CLEAR}

const TINY := 0.03 # Metres. Smaller shapes get fewer corners.

const PLAIN: Array[int] = [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]

static var _materials: Dictionary[int, StandardMaterial3D] = {}
static var _shapes: Dictionary[String, Array] = {} # Shapes made before, as arrays.

var place := Transform3D.IDENTITY

var _tools: Dictionary[Material, SurfaceTool] = {}


func box(size: Vector3, at: Vector3, color: String, round_by := 0.0, turn := Vector3.ZERO, look := Look.MATTE) -> void:
	if size[size.max_axis_index()] < TINY:
		round_by = 0.0
	var key := "box %s %.4f" % [size, round_by]
	if not _shapes.has(key):
		var mesh: Mesh
		if round_by > 0.0:
			mesh = Blocks.rounded_mesh(size, round_by, "plastic_black")
		else:
			var sharp := BoxMesh.new()
			sharp.size = size
			mesh = sharp
		_shapes[key] = Shapes.arrays_of(mesh, 0)
	_add(_shapes[key], at, color, turn, look)


## Upright until turned. `top` is the radius of the upper end, if it differs.
func rod(radius: float, height: float, at: Vector3, color: String, turn := Vector3.ZERO, look := Look.MATTE,
		top := -1.0, sides := 0) -> void:
	if sides == 0:
		sides = 10 if maxf(radius, top) < TINY / 2.0 else 16
	var key := "rod %.4f %.4f %.4f %d" % [radius, height, top, sides]
	if not _shapes.has(key):
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = radius
		mesh.top_radius = top if top >= 0.0 else radius
		mesh.height = height
		mesh.radial_segments = sides
		mesh.rings = 0
		_shapes[key] = Shapes.arrays_of(mesh, 0)
	_add(_shapes[key], at, color, turn, look)


func ball(size: Vector3, at: Vector3, color: String, turn := Vector3.ZERO, look := Look.MATTE, sides := 0) -> void:
	if sides == 0:
		sides = 9 if size[size.max_axis_index()] < TINY else 14
	var key := "ball %d" % sides
	if not _shapes.has(key):
		var mesh := SphereMesh.new()
		mesh.radius = 0.5
		mesh.height = 1.0
		mesh.radial_segments = sides
		mesh.rings = maxi(sides / 2 - 1, 3)
		_shapes[key] = Shapes.arrays_of(mesh, 0)
	_add(_shapes[key], at, color, turn, look, size)


func ring(radius: float, thick: float, at: Vector3, color: String, turn := Vector3.ZERO, look := Look.MATTE) -> void:
	var key := "ring %.4f %.4f" % [radius, thick]
	if not _shapes.has(key):
		var mesh := TorusMesh.new()
		mesh.inner_radius = radius - thick
		mesh.outer_radius = radius + thick
		mesh.rings = 24 if radius > TINY else 16
		mesh.ring_segments = 8 if radius > TINY else 5
		_shapes[key] = Shapes.arrays_of(mesh, 0)
	_add(_shapes[key], at, color, turn, look)


func tube(path: Array[Vector3], radius: float, color: String, look := Look.MATTE, sides := 6) -> void:
	var mesh := Shapes.tube(PackedVector3Array(path), radius, null, sides)
	_add(Shapes.arrays_of(mesh, 0), Vector3.ZERO, color, Vector3.ZERO, look)


## A smooth cable through some points.
func cable(points: Array[Vector3], radius: float, color: String, look := Look.MATTE) -> void:
	var curve := Curve3D.new()
	for i: int in points.size():
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 5.0
		curve.add_point(points[i], -along, along)
	var path: Array[Vector3] = []
	var steps := (points.size() - 1) * 7
	for i: int in steps + 1:
		path.append(curve.samplef(float(i) / 7.0))
	tube(path, radius, color, look, 5)


## A stuffed cushion lying flat: two domed cloths that meet in a corded seam,
## with its corners drawn out. `ribs` cords run across the top, as on corduroy.
func puff(size: Vector3, at: Vector3, color: String, turn := Vector3.ZERO, ribs := 0) -> void:
	var half := size / 2.0
	var across := maxi(ribs * 4, 16)
	var edge: Array[Vector3] = []
	for face: float in [1.0, -1.0]:
		var points := PackedVector3Array()
		var colors := PackedColorArray()
		var indices := PackedInt32Array()
		var cord := ribs > 0 and face > 0.0
		var columns := across if face > 0.0 else 16
		for j: int in 17:
			for i: int in columns + 1:
				var u := float(i) / columns * 2.0 - 1.0
				var v := j / 8.0 - 1.0
				# Closer rows toward the edges, where it turns.
				u = sin(u * PI / 2.0) * 0.5 + u * 0.5
				v = sin(v * PI / 2.0) * 0.5 + v * 0.5
				var dome := pow((1.0 - pow(absf(u), 4.0)) * (1.0 - pow(absf(v), 4.0)), 0.32)
				var ridge := absf(sin((u + 1.0) / 2.0 * ribs * PI)) if cord else 1.0
				points.append(Vector3(u * half.x * (0.93 + 0.07 * v * v),
						face * (half.y * dome * (1.0 if face > 0.0 else 0.75) + (ridge - 1.0) * 0.007 * dome),
						v * half.z * (0.93 + 0.07 * u * u)))
				colors.append(Color(color).darkened(0.3 * (1.0 - ridge)))
		for j: int in 16:
			for i: int in columns:
				var a := j * (columns + 1) + i
				var b := a + columns + 1
				if face > 0.0:
					indices.append_array([a, a + 1, b, a + 1, b + 1, b])
				else:
					indices.append_array([a, b, a + 1, a + 1, b, b + 1])
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i: int in points.size():
			tool.set_color(colors[i])
			tool.add_vertex(points[i])
		for i: int in indices:
			tool.add_index(i)
		tool.generate_normals()
		_tool(_material(Look.MATTE)).append_from(tool.commit(), 0, place * Transform3D(_turned(turn), at))
		if face > 0.0:
			for i: int in columns + 1:
				edge.append(points[i])
			for j: int in range(1, 17):
				edge.append(points[j * (columns + 1) + columns])
			for i: int in range(columns - 1, -1, -1):
				edge.append(points[16 * (columns + 1) + i])
			for j: int in range(15, -1, -1):
				edge.append(points[j * (columns + 1)])
	var welt: Array[Vector3] = []
	for i: int in edge.size():
		if i % 2 == 0 or i == edge.size() - 1:
			welt.append(at + _turned(turn) * edge[i])
	tube(welt, 0.006, Color(color).darkened(0.35).to_html(false).insert(0, "#"), Look.MATTE, 5)


## A flat outline in x and y with thickness along z.
func cut(outline: Array[Vector2], depth: float, at: Vector3, color: String, turn := Vector3.ZERO, look := Look.MATTE) -> void:
	var mesh := Shapes.prism(PackedVector2Array(outline), depth, null)
	_add(Shapes.arrays_of(mesh, 0), at, color, turn, look)


func lathe(outline: Array[Vector2], at: Vector3, color: String, turn := Vector3.ZERO, look := Look.MATTE, sides := 18,
		stretch := Vector2.ONE) -> void:
	var key := "lathe %s %d %s" % [outline, sides, stretch]
	if not _shapes.has(key):
		_shapes[key] = Shapes.arrays_of(Shapes.lathe(PackedVector2Array(outline), null, sides, stretch), 0)
	_add(_shapes[key], at, color, turn, look)


## A picture from ArcadeArt, facing +Z. Without the picture, a blank card.
func art(id: String, height: float, at: Vector3, turn := Vector3.ZERO, glow := 0.0) -> void:
	if not has_art(id):
		var shape: float = {"box": 0.75, "label": 1.25, "marquee": 4.0}.get(id.get_slice("/", 0), 0.667)
		var tint := Color.from_hsv(float(id.hash() % 100) / 100.0, 0.5, 0.45).to_html(false)
		box(Vector3(height * shape, height, 0.0004), at, "#" + tint, 0.0, turn, Look.GLOW if glow > 0.0 else Look.MATTE)
		return
	var mesh := ArcadeArt.panel(id, height, glow)
	_tool(mesh.surface_get_material(0)).append_from(Shapes.loose(mesh), 0, place * Transform3D(_turned(turn), at))


static func has_art(id: String) -> bool:
	return FileAccess.file_exists(ArcadeArt.LIST) and not ArcadeArt.find(id).is_empty()


## Puts the finished mesh in a prop. `near` hides it from farther away.
func finish(parent: Node3D, near := 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh()
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = near
	parent.add_child(node)
	return node


func mesh() -> ArrayMesh:
	var made := ArrayMesh.new()
	for material: Material in _tools:
		_tools[material].commit(made)
	return made


func _add(shape: Array, at: Vector3, color: String, turn: Vector3, look: Look, size := Vector3.ONE) -> void:
	var arrays := shape.duplicate()
	for extra: int in PLAIN:
		arrays[extra] = null
	if arrays[Mesh.ARRAY_INDEX] == null: # Shapes with and without an index cannot share a mesh.
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
	var paint := PackedColorArray()
	paint.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	paint.fill(Color(color))
	arrays[Mesh.ARRAY_COLOR] = paint
	var colored := ArrayMesh.new()
	colored.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var turned := _turned(turn)
	if size != Vector3.ONE:
		turned = turned * Basis.from_scale(size)
	_tool(_material(look)).append_from(Shapes.loose(colored), 0, place * Transform3D(turned, at))


static func _turned(turn: Vector3) -> Basis:
	return Basis.from_euler(turn * PI / 180.0)


func _tool(material: Material) -> SurfaceTool:
	if not _tools.has(material):
		var made := SurfaceTool.new()
		made.begin(Mesh.PRIMITIVE_TRIANGLES)
		made.set_material(material)
		_tools[material] = made
	return _tools[material]


static func _material(look: Look) -> StandardMaterial3D:
	if not _materials.has(look):
		var made := StandardMaterial3D.new()
		made.vertex_color_use_as_albedo = true
		made.vertex_color_is_srgb = true
		match look:
			Look.MATTE:
				made.roughness = 0.65
			Look.GLOSS:
				made.roughness = 0.22
			Look.METAL:
				made.roughness = 0.3
				made.metallic = 0.85
			Look.CLEAR:
				made.albedo_color.a = 0.16
				made.roughness = 0.05
				made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			Look.GLOW:
				made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				made.albedo_color = Color(1.6, 1.6, 1.6)
		_materials[look] = made
	return _materials[look]
