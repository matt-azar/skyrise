class_name HauntedNursery
extends PenthouseRoom
## Base for the things in the Merrows' nursery, doll room and bathroom.

const PICTURES := "res://art/textures/haunted_nursery/"
const N := "haunted_nursery_"

static var _pictured: Dictionary[String, StandardMaterial3D] = {}


func house() -> HauntedHouse:
	return HauntedHouse.of(self)


## Meters to the player, or a great many.
func away() -> float:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	return player.global_position.distance_to(global_position) if player != null else 999.0


func is_watched(at := Vector3.ZERO) -> bool:
	var found := house()
	return found != null and found.is_watched(to_global(at))


## Skin over a row of rings: carved wood, limbs, tails. Each ring is an ellipse,
## `radii` wide and high, square to the path.
static func loft(path: Array[Vector3], radii: Array[Vector2], material: Material, sides := 14, side_way := Vector3.RIGHT) -> ArrayMesh:
	var points := PackedVector3Array()
	var indices := PackedInt32Array()
	for i: int in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var across := (side_way - along * side_way.dot(along)).normalized()
		var up := along.cross(across).normalized()
		for j: int in sides:
			var angle := TAU * j / sides
			points.append(path[i] + across * cos(angle) * radii[i].x + up * sin(angle) * radii[i].y)
			if i > 0:
				var next := (j + 1) % sides
				_quad_of(indices, (i - 1) * sides + j, i * sides + j, i * sides + next, (i - 1) * sides + next)
	for end: int in [0, path.size() - 1]: # Closed ends.
		var middle := points.size()
		points.append(path[end])
		for j: int in sides:
			var next := (j + 1) % sides
			var ring := end * sides
			indices.append_array(PackedInt32Array([middle, ring + j, ring + next] if end == 0 else [middle, ring + next, ring + j]))
	return smooth(points, indices, material)


## Paint with a picture from art/textures/haunted_nursery on it.
static func pictured(file: String, tint := Color.WHITE, rough := 0.7, cut := false) -> StandardMaterial3D:
	var key := "%s %s %s %s" % [file, tint.to_html(), rough, cut]
	if not _pictured.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(PICTURES + file) as Texture2D
		made.albedo_color = tint
		made.roughness = rough
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if cut:
			made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			made.alpha_scissor_threshold = 0.5
		_pictured[key] = made
	return _pictured[key]


## Printed dress cloth that needs no UVs, seen from both sides.
static func dress_cloth(print_name: String, tint: Color, scale := 9.0) -> StandardMaterial3D:
	var key := "cloth %s %s %s" % [print_name, tint.to_html(), scale]
	if not _pictured.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(PICTURES + "print_%s.png" % print_name) as Texture2D
		made.albedo_color = tint
		made.roughness = 0.9
		made.cull_mode = BaseMaterial3D.CULL_DISABLED
		made.uv1_triplanar = true
		made.uv1_scale = Vector3.ONE * scale
		_pictured[key] = made
	return _pictured[key]


## A mesh whose every surface has an index, so that SurfaceTool can join it to
## others. Without `keeps_uv` it forgets where pictures go.
static func indexed(mesh: Mesh, keeps_uv := false) -> ArrayMesh:
	var made := ArrayMesh.new()
	for surface: int in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var lost := [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV2] if keeps_uv else [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]
		for extra: int in lost:
			arrays[extra] = null
		if arrays[Mesh.ARRAY_INDEX] == null:
			var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range(count))
		if keeps_uv and arrays[Mesh.ARRAY_TEX_UV] == null:
			var blank := PackedVector2Array()
			for point: Vector3 in arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				blank.append(Vector2(atan2(point.x, point.z) * 2.0, point.y))
			arrays[Mesh.ARRAY_TEX_UV] = blank
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		made.surface_set_material(surface, mesh.surface_get_material(surface))
	return made


## Joins all the meshes below a node in one, which is much quicker to draw.
static func fuse(root: Node3D) -> MeshInstance3D:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var one := node as MeshInstance3D
		var placed := one.transform
		var above := one.get_parent() as Node3D
		while above != root:
			placed = above.transform * placed
			above = above.get_parent() as Node3D
		var plain := indexed(one.mesh)
		for surface: int in plain.get_surface_count():
			var material := one.material_override if one.material_override != null else plain.surface_get_material(surface)
			if not tools.has(material):
				tools[material] = SurfaceTool.new()
				tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[material].set_material(material)
			tools[material].append_from(Shapes.loose(plain), surface, placed)
		one.get_parent().remove_child(one)
		one.free()
	var whole := MeshInstance3D.new()
	var merged := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(merged)
	whole.mesh = merged
	whole.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(whole)
	return whole


func say(text: String, seconds := 0.0) -> void:
	Captions.say(self, text, seconds)


# --- As in HauntedProp


func ball(radius: float, at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(HauntedShapes.sphere(Vector3.ONE * radius * 2, Blocks.material(material)), at, parent)


func lathe(outline: Array[Vector2], at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(HauntedShapes.lathe(PackedVector2Array(outline), Blocks.material(material)), at, parent)


func tube(path: Array[Vector3], radius: float, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(HauntedShapes.tube(PackedVector3Array(path), radius, Blocks.material(material)), Vector3.ZERO, parent)


func rounded(size: Vector3, radius: float, at: Vector3, material: String, parent: Node3D = self) -> MeshInstance3D:
	return part(HauntedShapes.rounded(size, radius, material), at, parent)
