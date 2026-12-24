class_name AtticKit
## Helpers shared by the puppet studio, the green room and the scene dock.

const NAVY := "#14213d r0.7"
const NAVY_GLOSS := "#14213d r0.25"
const ORANGE := "#c9652a r0.6"
const ORANGE_GLOSS := "#d06a28 r0.25"
const CREAM := "#d9cfb8 r0.75"
const CREAM_GLOSS := "#e2d8c2 r0.3"
const TEAL := "#2f6f73 r0.6"
const MUSTARD := "#c79a3a r0.6"
const BLACK := "#121316 r0.8"
const BRASS := "#b08a45 r0.3 m1"
const WARM_GLOW := "#ffd9a0 g3"


## Floor data can only give a script lists, so sizes and places come as those.
static func vec(numbers: Array) -> Vector3:
	return Vector3(numbers[0], numbers[1], numbers[2])


## Joins the still parts directly under a node into one mesh, so a figure made
## of thirty shapes draws like one of five. Parts under pivots stay apart.
static func fuse(node: Node3D) -> void:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for child: Node in node.get_children():
		var part := child as MeshInstance3D
		if part == null or part.get_child_count() > 0 or part.mesh.get_surface_count() != 1:
			continue
		if part.owner != null: # From the prop's scene, so its baked light goes by its name.
			continue
		var material := part.mesh.surface_get_material(0)
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
			tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[material].set_material(material)
		var arrays := Shapes.arrays_of(part.mesh, 0)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			arrays[extra] = null
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		# Indexed and unindexed parts can't share a surface: one kind would vanish.
		var loose := SurfaceTool.new()
		loose.create_from(plain, 0)
		loose.deindex()
		tools[material].append_from(Shapes.loose(loose.commit()), 0, part.transform)
		node.remove_child(part)
		part.queue_free()
	if tools.is_empty():
		return
	var merged := ArrayMesh.new()
	for material: Material in tools:
		tools[material].index()
		tools[material].commit(merged)
	var whole := MeshInstance3D.new()
	whole.mesh = merged
	whole.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.add_child(whole)


static func add(parent: Node3D, mesh: Mesh, at: Vector3, turn := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.rotation = turn
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node


static func ball(parent: Node3D, size: Vector3, at: Vector3, paint: String, turn := Vector3.ZERO, sides := 18) -> MeshInstance3D:
	return add(parent, Shapes.sphere(size, Blocks.material(paint), sides), at, turn)


static func rounded(parent: Node3D, size: Vector3, radius: float, at: Vector3, paint: String, turn := Vector3.ZERO) -> MeshInstance3D:
	return add(parent, Blocks.rounded_mesh(size, radius, paint), at, turn)


static func box(parent: Node3D, size: Vector3, at: Vector3, paint: String, turn := Vector3.ZERO) -> MeshInstance3D:
	return add(parent, Blocks.box_mesh(size, paint), at, turn)


static func lathe(parent: Node3D, outline: Array[Vector2], at: Vector3, paint: String, turn := Vector3.ZERO, sides := 24, stretch := Vector2.ONE) -> MeshInstance3D:
	return add(parent, Shapes.lathe(PackedVector2Array(outline), Blocks.material(paint), sides, stretch), at, turn)


static func tube(parent: Node3D, path: Array[Vector3], radius: float, paint: String, sides := 8) -> MeshInstance3D:
	return add(parent, Shapes.tube(PackedVector3Array(path), radius, Blocks.material(paint), sides), Vector3.ZERO)


static func cut(parent: Node3D, outline: Array[Vector2], depth: float, at: Vector3, paint: String, turn := Vector3.ZERO) -> MeshInstance3D:
	return add(parent, Shapes.prism(PackedVector2Array(outline), depth, Blocks.material(paint)), at, turn)


## A flat star outline.
static func star(size: float, points := 5, inner := 0.45) -> Array[Vector2]:
	var outline: Array[Vector2] = []
	for i: int in points * 2:
		var reach := size if i % 2 == 0 else size * inner
		outline.append(Vector2.from_angle(PI / 2.0 + PI * i / points) * reach)
	return outline


static func disc(radius: float, sides := 24) -> Array[Vector2]:
	var outline: Array[Vector2] = []
	for i: int in sides:
		outline.append(Vector2.from_angle(TAU * i / sides) * radius)
	return outline


static func ring(parent: Node3D, radius: float, thick: float, at: Vector3, paint: String, turn := Vector3.ZERO) -> MeshInstance3D:
	var path := PackedVector3Array()
	for i: int in 25:
		path.append(Vector3(cos(TAU * i / 24.0), sin(TAU * i / 24.0), 0) * radius)
	return add(parent, Shapes.tube(path, thick, Blocks.material(paint), 6), at, turn)


## True while the point is well inside what the player sees.
static func is_seen(from: Node3D, point: Vector3, reach := 12.0) -> bool:
	var eye := from.get_viewport().get_camera_3d()
	if eye == null:
		return false
	var way := point - eye.global_position
	return way.length() < reach and way.normalized().dot(-eye.global_basis.z) > 0.55


## A soft, unshadowed material showing a painting.
static func canvas(texture: Texture2D, glow := 0.12) -> StandardMaterial3D:
	var cloth := StandardMaterial3D.new()
	cloth.albedo_texture = texture
	cloth.roughness = 0.95
	cloth.emission_enabled = glow > 0.0
	cloth.emission_texture = texture
	cloth.emission_energy_multiplier = glow
	cloth.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return cloth
