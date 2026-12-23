class_name BowlingAssembly
## Many small still parts made by a script, drawn as one mesh. Painted parts keep
## their colors in the mesh's points, so a dozen colors cost one draw.
##
## Ask for parts, then `build`. Sizes are in meters, as in Prop.

static var _paints: Dictionary[String, StandardMaterial3D] = {}
static var _letters: Dictionary[String, Mesh] = {}

var _tools: Dictionary[Material, SurfaceTool] = {}


## A mesh from art/models/bowling, such as "shoes", "teal".
static func model(file: String, part: String) -> Mesh:
	var scene := (load("res://art/models/bowling/%s.glb" % file) as PackedScene).instantiate()
	var mesh := (scene.get_node(NodePath(part)) as MeshInstance3D).mesh
	scene.free()
	return mesh


func box(size: Vector3, at: Vector3, material: String, turn := Vector3.ZERO) -> void:
	add(Blocks.box_mesh(size, "chrome"), at, material, turn)


func rounded(size: Vector3, radius: float, at: Vector3, material: String, turn := Vector3.ZERO) -> void:
	add(Blocks.rounded_mesh(size, radius, "chrome"), at, material, turn)


func cylinder(radius: float, height: float, at: Vector3, material: String, turn := Vector3.ZERO, sides := 20) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 0
	add(mesh, at, material, turn)


func ball(size: Vector3, at: Vector3, material: String, turn := Vector3.ZERO, sides := 14) -> void:
	add(Shapes.sphere(size, null, sides), at, material, turn)


func lathe(outline: Array[Vector2], at: Vector3, material: String, turn := Vector3.ZERO, sides := 18) -> void:
	add(Shapes.lathe(PackedVector2Array(outline), null, sides), at, material, turn)


func tube(path: Array[Vector3], radius: float, material: String, sides := 8) -> void:
	add(Shapes.tube(PackedVector3Array(path), radius, null, sides), Vector3.ZERO, material)


func prism(outline: PackedVector2Array, depth: float, at: Vector3, material: String, turn := Vector3.ZERO) -> void:
	add(Shapes.prism(outline, depth, null), at, material, turn)


## Flat letters, centered on `at` and facing +Z.
func text(line: String, height: float, at: Vector3, material: String, font := "sign", turn := Vector3.ZERO) -> void:
	var face := Lettering.font(font)
	var scale := height / 64.0
	var pen := -face.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x / 2.0
	var basis := Basis.from_euler(turn * PI / 180.0)
	for i: int in line.length():
		var wide := face.get_string_size(line[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
		if line[i] != " ":
			var place := basis * Vector3((pen + wide / 2.0) * scale, 0, 0)
			_append(_letter(line[i], font), Transform3D(basis.scaled_local(Vector3.ONE * scale), at + place), material)
		pen += wide


func add(mesh: Mesh, at: Vector3, material: String, turn := Vector3.ZERO) -> void:
	_append(mesh, Transform3D(Basis.from_euler(turn * PI / 180.0), at), material)


## Adds a mesh that already has its own colors and material, such as a `model`.
func whole(mesh: Mesh, where: Transform3D) -> void:
	_tool(mesh.surface_get_material(0)).append_from(mesh, 0, where)


func build() -> ArrayMesh:
	var made := ArrayMesh.new()
	for material: Material in _tools:
		_tools[material].commit(made)
	return made


func _append(mesh: Mesh, where: Transform3D, material: String) -> void:
	var arrays := mesh.surface_get_arrays(0)
	for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		arrays[extra] = null
	var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	if arrays[Mesh.ARRAY_INDEX] == null: # SurfaceTool drops these if an indexed mesh follows.
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range(count))
	var colors := PackedColorArray()
	colors.resize(count)
	colors.fill(Color(material.get_slice(" ", 0)) if material.begins_with("#") else Color.WHITE)
	arrays[Mesh.ARRAY_COLOR] = colors
	var plain := ArrayMesh.new()
	plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_tool(_paint(material) if material.begins_with("#") else Blocks.material(material)).append_from(plain, 0, where)


func _tool(material: Material) -> SurfaceTool:
	if not _tools.has(material):
		_tools[material] = SurfaceTool.new()
		_tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[material].set_material(material)
	return _tools[material]


## One material for every color with the same finish. Glowing paint stays apart.
static func _paint(id: String) -> StandardMaterial3D:
	if id.contains(" g") or id.contains(" a"):
		return Blocks.paint(id)
	var finish := id.substr(id.find(" ") + 1) if id.contains(" ") else "r0.6"
	if not _paints.has(finish):
		var paint := Blocks.paint("#ffffff " + finish).duplicate() as StandardMaterial3D
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		_paints[finish] = paint
	return _paints[finish]


static func _letter(letter: String, font: String) -> Mesh:
	var key := font + letter
	if not _letters.has(key):
		var mesh := TextMesh.new()
		mesh.text = letter
		mesh.font = Lettering.font(font)
		mesh.font_size = 64
		mesh.pixel_size = 1.0
		mesh.depth = 0.0
		mesh.curve_step = 6.0
		_letters[key] = mesh
	return _letters[key]
