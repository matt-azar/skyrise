class_name SchoolKit
## What the school's props share: pictures cut from their sheets, joined meshes,
## and whether anyone is looking.
##
## Sheets are in art/pictures/school. data/school/pictures.json says where on them
## each picture is, and what looking at it tells you.

const FOLDER := "res://art/pictures/school/"
const INDEX := "res://data/school/pictures.json"
const OCHRE := "#c8923a r0.42"
const TEAL := "#24594a r0.5"
const CHROME := "#c9ccca r0.22 m0.9"
const STEEL := "#8d9490 r0.45 m0.5"

static var _index: Dictionary = {}
static var _paints: Dictionary[String, StandardMaterial3D] = {}
static var _shapes: Dictionary[String, Mesh] = {}


static func about(id: String) -> Dictionary:
	if _index.is_empty():
		_index = Building.read_json(INDEX)
	if not _index.has(id):
		push_error("No school picture called " + id)
		return {"sheet": "signs", "at": [0, 0, 1, 1], "shape": 1.0, "says": ""}
	return _index[id]


static func says(id: String) -> String:
	return about(id).says


## Where a picture is on its sheet, from 0 to 1.
static func cell(id: String) -> Rect2:
	var at: Array = about(id).at
	return Rect2(at[0], at[1], at[2], at[3])


static func sheet(id: String) -> Texture2D:
	return load(FOLDER + String(about(id).sheet) + ".webp") as Texture2D


## Paper with a whole sheet on it. `glow` above 0 makes it shine by itself.
static func paint(sheet_name: String, glow := 0.0) -> StandardMaterial3D:
	var key := "%s %s" % [sheet_name, glow]
	if not _paints.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(FOLDER + sheet_name + ".webp") as Texture2D
		made.roughness = 0.85
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if glow > 0.0:
			made.emission_enabled = true
			made.emission_texture = made.albedo_texture
			made.emission_energy_multiplier = glow
		_paints[key] = made
	return _paints[key]


## One picture on a flat sheet facing +Z. `part` picks a piece of it.
static func picture(id: String, size: Vector2, glow := 0.0, part := Rect2(0, 0, 1, 1)) -> ArrayMesh:
	var from := cell(id)
	return patch(Rect2(from.position + part.position * from.size, part.size * from.size), size, paint(about(id).sheet, glow))


## A picture cut round, `wide` across.
static func disc(id: String, wide: float) -> ArrayMesh:
	var from := cell(id)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint(about(id).sheet))
	tool.set_normal(Vector3.BACK)
	for i: int in 32:
		for spot: Vector2 in [Vector2.ZERO, Vector2.from_angle(-TAU * i / 32.0), Vector2.from_angle(-TAU * (i + 1) / 32.0)]:
			tool.set_uv(from.position + (spot * Vector2(0.5, -0.5) + Vector2(0.5, 0.5)) * from.size)
			tool.add_vertex(Vector3(spot.x, spot.y, 0) * wide / 2.0)
	return tool.commit()


static func patch(uv: Rect2, size: Vector2, material: Material) -> ArrayMesh:
	var half := size / 2.0
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-half.x, half.y, 0), Vector3(half.x, half.y, 0), Vector3(half.x, -half.y, 0), Vector3(-half.x, -half.y, 0)])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([uv.position, Vector2(uv.end.x, uv.position.y), uv.end, Vector2(uv.position.x, uv.end.y)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh


## A part of one of the school's models, such as `shape("lockers/lockers", "Door")`
## from art/models/school_lockers/lockers.glb. tools/school/models/ makes them.
static func shape(file: String, id: String) -> ArrayMesh:
	var key := file + "/" + id
	if not _shapes.has(key):
		var scene := (load("res://art/models/school_%s.glb" % file) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_shapes[file + "/" + String(node.name)] = (node as MeshInstance3D).mesh
		scene.free()
	return _shapes[key] as ArrayMesh


## One mesh from many, [[mesh, transform], ...], with a surface for each material.
static func join(pieces: Array[Array]) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for piece: Array in pieces:
		var mesh := piece[0] as Mesh
		for i: int in mesh.get_surface_count():
			var material := mesh.surface_get_material(i)
			if not tools.has(material):
				tools[material] = SurfaceTool.new()
				tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[material].set_material(material)
			var arrays := mesh.surface_get_arrays(i)
			for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV2]:
				arrays[extra] = null
			var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			if arrays[Mesh.ARRAY_TEX_UV] == null:
				var blank := PackedVector2Array()
				blank.resize(count)
				arrays[Mesh.ARRAY_TEX_UV] = blank
			if arrays[Mesh.ARRAY_INDEX] == null:
				arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range(count))
			var plain := ArrayMesh.new()
			plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			tools[material].append_from(Shapes.loose(plain), 0, piece[1])
	var result := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(result)
	return result


static func at(x: float, y: float, z: float, turn := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), Vector3(x, y, z))


static func bar(path: Array[Vector3], radius: float, material: String, sides := 7) -> ArrayMesh:
	return Shapes.tube(PackedVector3Array(path), radius, Blocks.material(material), sides)


## A mesh repeated many times at the cost of one, each in its own color if there are any.
static func crowd(parent: Node3D, mesh: Mesh, places: Array[Transform3D], colors := PackedColorArray()) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = not colors.is_empty()
	many.mesh = mesh
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
		if many.use_colors:
			many.set_instance_color(i, colors[i].srgb_to_linear())
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node


## Whether the player could see a point right now.
static func is_watched(from: Node3D, point: Vector3) -> bool:
	var camera := from.get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(point):
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, point, 1)
	var hit := from.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (hit.position as Vector3).distance_to(point) < 0.8


static func player(from: Node) -> Player:
	return from.get_tree().get_first_node_in_group(&"player") as Player


## Something small to carry. Using it says its line.
static func keepsake(id: String, title: String, words: String, mesh: Mesh, size: Vector3, verb := "Look") -> Held:
	var held := Held.new(StringName("school_" + id), title, size)
	Blocks.add_mesh(held, "Mesh", mesh, Vector3(0, size.y / 2.0, 0))
	held.verb = verb
	held.on_use = func(by: Player) -> void: Captions.say(by, words)
	return held
