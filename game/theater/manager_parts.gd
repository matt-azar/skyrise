class_name ManagerParts
## Helpers for the office, the coat check and the promenade: turning many small
## parts into one mesh, and holding a page up to read.

static var _cloth: StandardMaterial3D


## Turns the meshes directly under a node into one, with a surface for each
## material. With `colors`, plain paint becomes vertex color, so that everything
## shares one soft material.
static func merge(root: Node3D, colors := false) -> MeshInstance3D:
	var mesh := merged(root, colors)
	for node: Node in root.get_children():
		if node is MeshInstance3D:
			root.remove_child(node)
			node.free()
	var made := Blocks.add_mesh(root, "Parts", mesh, Vector3.ZERO)
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	if mesh.get_aabb().get_longest_axis_size() < Prop.SMALL:
		made.visibility_range_end = Prop.SMALL_REACH
	return made


static func merged(root: Node3D, colors := false) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for node: Node in root.get_children():
		var part := node as MeshInstance3D
		if part == null:
			continue
		for surface: int in part.mesh.get_surface_count():
			var paint := part.mesh.surface_get_material(surface)
			var material: Material = cloth() if colors else paint
			if not tools.has(material):
				tools[material] = SurfaceTool.new()
				tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[material].set_material(material)
			var arrays := Shapes.arrays_of(part.mesh, surface)
			for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				arrays[extra] = null
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			if arrays[Mesh.ARRAY_INDEX] == null: # Turned and bent shapes. They would be lost beside boxes.
				arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range(points.size()))
			if colors:
				var tints := PackedColorArray()
				tints.resize(points.size())
				tints.fill((paint as StandardMaterial3D).albedo_color.darkened(0.2))
				arrays[Mesh.ARRAY_COLOR] = tints
			var plain := ArrayMesh.new()
			plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			tools[material].append_from(Shapes.loose(plain), 0, part.transform)
	var result := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(result)
	return result


## Wool and felt, colored by the vertices.
static func cloth() -> StandardMaterial3D:
	if _cloth == null:
		_cloth = StandardMaterial3D.new()
		_cloth.vertex_color_use_as_albedo = true
		_cloth.vertex_color_is_srgb = true
		_cloth.roughness = 0.95
		_cloth.rim_enabled = true
		_cloth.rim = 0.12
		_cloth.rim_tint = 0.7
		_cloth.normal_enabled = true
		_cloth.normal_texture = load("res://art/textures/fabric/normal.jpg") as Texture2D
		_cloth.uv1_triplanar = true
		_cloth.uv1_scale = Vector3.ONE * 5.0
	return _cloth


## A round face toward +z that shows a whole picture.
static func disc(radius: float, material: Material, sides := 48) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	tool.set_normal(Vector3.BACK)
	for i: int in sides:
		for way: Vector2 in [Vector2.ZERO, Vector2.UP.rotated(TAU * i / sides), Vector2.UP.rotated(TAU * (i + 1) / sides)]:
			tool.set_uv(Vector2(0.5, 0.5) + way / 2.0)
			tool.add_vertex(Vector3(way.x, -way.y, 0) * radius)
	return tool.commit()


## Copies of one mesh, drawn together.
static func many(mesh: Mesh, places: Array[Transform3D], parent: Node3D) -> MultiMesh:
	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.mesh = mesh
	copies.instance_count = places.size()
	for i: int in places.size():
		copies.set_instance_transform(i, places[i])
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = copies
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(shown)
	return copies


## Holds up a page from data/documents that is not lying anywhere.
static func read(player: Player, id: String) -> void:
	if player.station != null:
		return
	var page := Document.new()
	page.name = "PageInHand"
	page.text = id
	page.position = Vector3(0, -50, 0) # Never flashes in front of the eyes.
	player.get_parent().add_child(page)
	page.global_transform = player.camera.global_transform * Transform3D(Basis.from_euler(Vector3(PI / 2.0 - 0.6, 0, 0)), Vector3(0.12, -0.42, -0.4))
	page.finished.connect(page.queue_free)
	page.use(player)


## Something carried low in the hand, that F brings up to the eyes.
static func closer(item: Held, low: Transform3D, near: Transform3D) -> void:
	item.data["close"] = false
	item.pose = low
	item.verb = "Look closer"
	item.on_use = func(_player: Player) -> void:
		item.data.close = not item.data.close
		item.pose = near if item.data.close else low
		item.transform = item.pose
		item.verb = "Lower it" if item.data.close else "Look closer"
		(item.get_parent() as Hands).describe()
