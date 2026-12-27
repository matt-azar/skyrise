class_name BoundBooks
## Bound books put on a shelf by a script and drawn as one mesh. They are those of
## tools/assets/store_things.py, stretched to the sizes asked for.
##   var shelf := BoundBooks.new()
##   shelf.stand(Vector3(0.04, 0.25, 0.17), Vector3(x, 0, 0), "red")
##   part(shelf.build(), Vector3.ZERO)

const FILE := "res://art/models/store_things/store_things.glb"
const COVERS: Dictionary[String, Color] = {"brown": Color("4a3022"), "green": Color("1f3f33"), "red": Color("6a231b"), "blue": Color("26374c"), "buff": Color("8f7c54"), "gray": Color("5c6061")}

static var _shelved: ArrayMesh
static var _meshes: Dictionary[String, Array] = {} ## The surfaces of each book, and their materials

var _tools: Dictionary[Material, SurfaceTool] = {}


## The binding most like a paint.
static func like(paint: Color) -> String:
	var best := "brown"
	var least := INF
	for cover: String in COVERS:
		var other := COVERS[cover]
		var far := absf(angle_difference(paint.h * TAU, other.h * TAU)) * minf(paint.s, other.s) + absf(paint.s - other.s) + absf(paint.v - other.v) * 0.6
		if far < least:
			least = far
			best = cover
	return best


## A book on its foot with its spine to +Z, `size` wide, high and deep. `look` is "bands" or "plain".
## It leans by `tilt` degrees, and is turned by `turn`, about its foot.
func stand(size: Vector3, at: Vector3, cover: String, look := "bands", tilt := 0.0, turn := 0.0) -> void:
	_put("book_%s_%s" % [cover, look], size, at, Basis.from_euler(Vector3(0, deg_to_rad(turn), deg_to_rad(tilt))))


## A book on its side, `size.x` long.
func lay(size: Vector3, at: Vector3, cover: String, turn := 0.0) -> void:
	_put("book_%s_lying" % cover, size, at, Basis(Vector3.UP, deg_to_rad(turn)))


func build() -> ArrayMesh:
	var made := ArrayMesh.new()
	for material: Material in _tools:
		_tools[material].commit(made)
	return made


func _put(thing: String, size: Vector3, at: Vector3, basis: Basis) -> void:
	if _meshes.is_empty():
		_read()
	var parts: Array = _meshes[thing]
	var room: AABB = parts[0]
	var fit := basis * Basis.from_scale(size / room.size)
	var foot := Vector3(room.get_center().x, room.position.y, room.get_center().z)
	for i: int in range(1, parts.size()):
		var mesh: Mesh = parts[i]
		for surface: int in mesh.get_surface_count():
			var material := mesh.surface_get_material(surface)
			if not _tools.has(material):
				_tools[material] = SurfaceTool.new()
				_tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
				_tools[material].set_material(material)
			_tools[material].append_from(Shapes.loose(mesh), surface, Transform3D(fit, at - fit * foot))


static func _read() -> void:
	var scene := (load(FILE) as PackedScene).instantiate()
	for node: Node in scene.get_children():
		var made := node as MeshInstance3D
		if made == null or not made.name.begins_with("book_"):
			continue
		var whole := String(made.name).get_slice("__", 0)
		if not _meshes.has(whole):
			_meshes[whole] = [made.mesh.get_aabb()]
		else:
			_meshes[whole][0] = (_meshes[whole][0] as AABB).merge(made.mesh.get_aabb())
		_meshes[whole].append(made.mesh)
	scene.free()


## One plain book a meter each way for a `MultiMesh` of many, standing with its spine toward +Z at z = 0.
## Its cloth takes its color from the copy. The spine is round, with raised bands and gilt lines.
static func shelved() -> ArrayMesh:
	if _shelved != null:
		return _shelved
	var cloth := StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo = true
	cloth.vertex_color_is_srgb = true
	cloth.roughness = 0.6
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(cloth)
	_round(tool, 0.0, 1.0, 0.0, 1.0)
	for low: float in [0.2, 0.4, 0.62, 0.8]: # Darker below each band, where dust and shadow lie.
		_round(tool, low - 0.012, low, 0.0008, 0.45)
		_round(tool, low, low + 0.02, 0.014, 1.0)
	for side: float in [-1.0, 1.0]: # The boards stand a little above and before the pages.
		_quad(tool, Vector3(side * 0.5, 0, -0.06 if side > 0 else -1.0), Vector3(0, 0, -0.94 * side), Vector3.UP, Vector3(side, 0, 0))
		_quad(tool, Vector3(side * 0.45 - 0.05, 1, -0.06), Vector3(0.1, 0, 0), Vector3(0, 0, -0.94), Vector3.UP)
		_quad(tool, Vector3(side * 0.45 - 0.05, 0, -1.0), Vector3(0.1, 0, 0), Vector3.UP, Vector3.FORWARD)
		_quad(tool, Vector3(side * 0.4, 0.97, -0.06 if side < 0 else -1.0), Vector3(0, 0, 0.94 * side), Vector3(0, 0.03, 0), Vector3(-side, 0, 0))
	_quad(tool, Vector3(-0.5, 1, -0.02), Vector3(1, 0, 0), Vector3(0, 0, -0.06), Vector3.UP)
	tool.commit(_new_shelved())
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("#a98646 r0.4 m0.6"))
	for low: float in [0.06, 0.225, 0.785, 0.94]:
		_round(tool, low, low + 0.009, 0.003, 1.0)
	tool.commit(_shelved)
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("#c9b88f r0.9"))
	_quad(tool, Vector3(-0.4, 0.97, -0.06), Vector3(0.8, 0, 0), Vector3(0, 0, -0.92), Vector3.UP)
	_quad(tool, Vector3(-0.4, 0.03, -0.98), Vector3(0.8, 0, 0), Vector3(0, 0.94, 0), Vector3.FORWARD)
	tool.commit(_shelved)
	return _shelved


static func _new_shelved() -> ArrayMesh:
	_shelved = ArrayMesh.new()
	return _shelved


## A strip round the spine between two heights, standing out by `out`.
static func _round(tool: SurfaceTool, low: float, high: float, out: float, light: float) -> void:
	const STEPS := 5
	tool.set_color(Color(light, light, light))
	for i: int in STEPS:
		var from := PI * i / STEPS
		var to := PI * (i + 1) / STEPS
		for corner: Vector2 in [Vector2(from, low), Vector2(from, high), Vector2(to, high), Vector2(from, low), Vector2(to, high), Vector2(to, low)] as Array[Vector2]:
			tool.set_normal(Vector3(-cos(corner.x), 0, sin(corner.x) + 0.05).normalized())
			tool.add_vertex(Vector3(-cos(corner.x) * 0.5, corner.y, -0.06 + sin(corner.x) * (0.055 + out)))


static func _quad(tool: SurfaceTool, at: Vector3, along: Vector3, up: Vector3, normal: Vector3) -> void:
	tool.set_color(Color.WHITE)
	tool.set_normal(normal)
	var corners := [at, at + up, at + up + along, at, at + up + along, at + along] if along.cross(up).dot(normal) > 0.0 else [at, at + along, at + up + along, at, at + up + along, at + up]
	for corner: Vector3 in corners as Array[Vector3]:
		tool.add_vertex(corner)
