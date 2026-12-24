extends RefCounted
## Builds many small painted parts as one mesh, so a whole shelf or toy draws at
## once. Add parts, then hang `mesh()` on something with `Prop.part`.
## `picture` adds boxes with art from a sheet, which come out as a second mesh.

const SHEETS := "res://art/textures/mall_east15/"

static var _paint: Dictionary[String, StandardMaterial3D] = {}
static var _balls: Dictionary[int, ArrayMesh] = {} # One meter across, by how many sides.

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _art_points := PackedVector3Array()
var _art_normals := PackedVector3Array()
var _art_places := PackedVector2Array()


static func at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


## Turned by degrees about x, y and z.
static func turned(x: float, y: float, z: float, degrees: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(degrees * PI / 180.0), Vector3(x, y, z))


func add(shape: Mesh, place: Transform3D, color: String) -> void:
	var arrays := shape.surface_get_arrays(0)
	var points := place * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var way := Transform3D(place.basis.inverse().transposed(), Vector3.ZERO)
	var normals := way * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)
	if arrays[Mesh.ARRAY_INDEX] != null:
		for i: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
			_points.append(points[i])
			_normals.append(normals[i].normalized())
	else:
		_points.append_array(points)
		_normals.append_array(normals)
	var first := _colors.size()
	_colors.resize(_points.size())
	var tint := Color(color)
	for i: int in range(first, _colors.size()):
		_colors[i] = tint


func box(size: Vector3, place: Transform3D, color: String) -> void:
	var shape := BoxMesh.new()
	shape.size = size
	add(shape, place, color)


func soft(size: Vector3, radius: float, place: Transform3D, color: String) -> void:
	add(Blocks.rounded_mesh(size, radius, "#ffffff"), place, color)


func ball(size: Vector3, place: Transform3D, color: String, sides := 14) -> void:
	if not _balls.has(sides):
		_balls[sides] = Shapes.sphere(Vector3.ONE, null, sides)
	add(_balls[sides], place.scaled_local(size), color)


## `top` is the radius at the upper end, if it is not the same.
func rod(radius: float, height: float, place: Transform3D, color: String, top := -1.0, sides := 14) -> void:
	var shape := CylinderMesh.new()
	shape.bottom_radius = radius
	shape.top_radius = radius if top < 0.0 else top
	shape.height = height
	shape.radial_segments = sides
	shape.rings = 0
	add(shape, place, color)


func lathe(outline: Array[Vector2], place: Transform3D, color: String, sides := 18) -> void:
	add(Shapes.lathe(PackedVector2Array(outline), null, sides), place, color)


func tube(path: Array[Vector3], radius: float, place: Transform3D, color: String, sides := 8) -> void:
	add(Shapes.tube(PackedVector3Array(path), radius, null, sides), place, color)


func prism(outline: Array[Vector2], depth: float, place: Transform3D, color: String) -> void:
	add(Shapes.prism(PackedVector2Array(outline), depth, null), place, color)


## A box whose front (+Z) shows `front` of the sheet. Its other sides take the
## color found at `edge`, except the top if `lid` is given.
func picture(size: Vector3, place: Transform3D, front: Rect2, edge: Vector2, lid := Rect2()) -> void:
	var half := size / 2.0
	for face: int in 6:
		var axis: int = [2, 2, 0, 0, 1, 1][face]
		var side := 1.0 if face % 2 == 0 else -1.0
		var out := Vector3.ZERO
		out[axis] = side
		var up := Vector3.UP if axis != 1 else Vector3(0, 0, -side)
		var right := up.cross(out)
		var art := front if face == 0 else lid if face == 4 else Rect2()
		var corners: Array[Vector3] = []
		var places: Array[Vector2] = []
		for corner: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
			corners.append(place * ((out + right * corner.x + up * corner.y) * half))
			places.append(edge if not art.has_area() else art.position + art.size * Vector2(corner.x + 1, 1 - corner.y) / 2.0)
		var normal := (place.basis * out).normalized()
		for i: int in [0, 1, 2, 0, 2, 3]:
			_art_points.append(corners[i])
			_art_normals.append(normal)
			_art_places.append(places[i])


## Solid letters facing +Z, centered. `size` is about the height of a capital.
func words(text: String, font: String, size: float, depth: float, place: Transform3D, color: String) -> void:
	var letters := TextMesh.new()
	letters.text = text
	letters.font = Lettering.font(font)
	letters.font_size = 48
	letters.pixel_size = size / 34.0
	letters.curve_step = 6.0
	letters.depth = depth
	add(letters, place, color)


## Everything added so far, in the paint of that roughness. "glow" shines.
func mesh(rough := 0.5, metal := 0.0, glow := 0.0) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, paint(rough, metal, glow))
	return made


func art_mesh(sheet: String) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _art_points
	arrays[Mesh.ARRAY_NORMAL] = _art_normals
	arrays[Mesh.ARRAY_TEX_UV] = _art_places
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, art_paint(sheet))
	return made


static func paint(rough := 0.5, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var key := "%.2f %.2f %.2f" % [rough, metal, glow]
	if not _paint.has(key):
		var made := StandardMaterial3D.new()
		made.vertex_color_use_as_albedo = true
		made.vertex_color_is_srgb = true
		made.roughness = rough
		made.metallic = metal
		if glow > 0.0:
			made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			made.albedo_color = Color(glow, glow, glow)
		_paint[key] = made
	return _paint[key]


static func art_paint(sheet: String) -> StandardMaterial3D:
	if not _paint.has(sheet):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(SHEETS + sheet + ".webp") as Texture2D
		made.roughness = 0.42
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_paint[sheet] = made
	return _paint[sheet]


## Redraws a merged prop's plain paints as one surface instead of one for each
## color. Its lightmap still fits, because the points and their second UVs stay.
static func gather(prop: Node3D) -> void:
	var model := prop.get_node_or_null(^"Model") as MeshInstance3D
	if model == null:
		return
	var old := model.mesh as ArrayMesh
	if not old.has_meta(&"gathered"): # Copies of a prop share the mesh.
		old.set_meta(&"gathered", _gather(old))
	model.mesh = old.get_meta(&"gathered") as ArrayMesh


static func _gather(old: ArrayMesh) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var places := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var others: Array[int] = []
	for surface: int in old.get_surface_count():
		var worn := old.surface_get_material(surface) as StandardMaterial3D
		if worn == null or worn.albedo_texture != null or worn.emission_enabled \
				or worn.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or worn.metallic > 0.5:
			others.append(surface)
			continue
		var arrays := old.surface_get_arrays(surface)
		var first := points.size()
		points.append_array(arrays[Mesh.ARRAY_VERTEX])
		normals.append_array(arrays[Mesh.ARRAY_NORMAL])
		places.append_array(arrays[Mesh.ARRAY_TEX_UV2])
		var tint := PackedColorArray()
		tint.resize(points.size() - first)
		tint.fill(worn.albedo_color)
		colors.append_array(tint)
		for i: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
			indices.append(first + i)
	var made := ArrayMesh.new()
	made.lightmap_size_hint = old.lightmap_size_hint
	if not points.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV2] = places
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		made.surface_set_material(0, paint(0.45))
	for surface: int in others:
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, old.surface_get_arrays(surface))
		made.surface_set_material(made.get_surface_count() - 1, old.surface_get_material(surface))
	return made


## A chrome lever with a knob on it, standing at a pivot.
static func lever(prop: Prop, spot: Vector3, height: float, thick := 0.01, knob := 0.026) -> Node3D:
	var stem := prop.pivot(spot)
	var kit := new()
	kit.rod(thick, height, at(0, height / 2.0, 0), "#c8ccd4")
	kit.ball(Vector3.ONE * knob * 2.0, at(0, height, 0), "#d8443c")
	prop.part(kit.mesh(0.25, 0.1), Vector3.ZERO, stem)
	return stem


## Where the player is, or null.
static func player(from: Node) -> Player:
	return from.get_tree().get_first_node_in_group(&"player") as Player


static func near(from: Node3D, reach: float) -> bool:
	var who := player(from)
	return who != null and who.global_position.distance_squared_to(from.global_position) < reach * reach
