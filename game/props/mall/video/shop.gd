extends Prop
## Base for the props of the three shops on the east side of level 17: flat
## pictures from a shared sheet, and where the player stands and points.

const Art := preload("res://game/props/mall/video/art.gd")
const SHEETS := "res://art/mall/"

static var _papers: Dictionary[String, StandardMaterial3D] = {}


func visitor() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


func is_near(reach: float) -> bool:
	var player := visitor()
	return player != null and player.global_position.distance_squared_to(global_position) < reach * reach


## Printed paper from a sheet of pictures. It glows a little, so that it can be
## read in a corner.
static func paper(sheet: String, glow := 0.12, rough := 0.5) -> StandardMaterial3D:
	var key := "%s %.2f %.2f" % [sheet, glow, rough]
	if not _papers.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(SHEETS + sheet + ".webp") as Texture2D
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		material.roughness = rough
		if glow > 0.0:
			material.emission_enabled = true
			material.emission_texture = material.albedo_texture
			material.emission_energy_multiplier = glow
		_papers[key] = material
	return _papers[key]


## Flat pictures facing +Z, drawn as one mesh. Each is [place on the sheet, size, transform].
static func cards(list: Array, material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	for card: Array in list:
		var uv: Rect2 = card[0]
		var half: Vector2 = card[1] / 2.0
		var at: Transform3D = card[2]
		for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			tool.set_normal(at.basis.z)
			tool.set_uv(uv.position + uv.size * Vector2(corner.x + 1, 1 - corner.y) / 2.0)
			tool.add_vertex(at * Vector3(corner.x * half.x, corner.y * half.y, 0))
	return tool.commit()


## Adds plain boxes as one mesh: [size, middle, material, basis].
func boxes(list: Array, parent: Node3D = self) -> void:
	var pieces: Array[Array] = []
	for one: Array in list:
		var mesh := BoxMesh.new()
		mesh.size = one[0]
		pieces.append([mesh, 0, Blocks.material(one[2]), Transform3D(one[3] if one.size() > 3 else Basis.IDENTITY, one[1])])
	part(welded(pieces), Vector3.ZERO, parent)


## Makes one mesh of the parts that a script has put straight under `parent`,
## except those in `keep`, which move or change.
func weld(parent: Node3D = self, keep: Array[Node3D] = []) -> void:
	var pieces: Array[Array] = []
	for child: Node in parent.get_children():
		var node := child as MeshInstance3D
		if node == null or node in keep or node.mesh == null or not node.visible or node.get_child_count() > 0 or node.gi_mode != GeometryInstance3D.GI_MODE_DYNAMIC:
			continue
		for surface: int in node.mesh.get_surface_count():
			var paint := node.material_override if node.material_override != null else node.mesh.surface_get_material(surface)
			pieces.append([node.mesh, surface, paint, node.transform])
		node.free()
	if not pieces.is_empty():
		part(welded(pieces), Vector3.ZERO, parent)


## One mesh from many: [mesh, surface, material, transform]. Plain paints share
## a surface and keep their colors in its corners.
static func welded(pieces: Array[Array]) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for piece: Array in pieces:
		var paint := piece[2] as StandardMaterial3D
		var plain := paint != null and paint.albedo_texture == null and not paint.emission_enabled and paint.metallic < 0.05 and paint.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
		var shared: Material = _plain(paint.roughness) if plain else piece[2]
		if not tools.has(shared):
			tools[shared] = SurfaceTool.new()
			tools[shared].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[shared].set_material(shared)
		var tool := tools[shared]
		var arrays := (piece[0] as Mesh).surface_get_arrays(piece[1])
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var places: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
		var colors := PackedColorArray()
		if plain and paint.vertex_color_use_as_albedo and arrays[Mesh.ARRAY_COLOR] != null:
			colors = arrays[Mesh.ARRAY_COLOR] # Welded once already.
		var at: Transform3D = piece[3]
		for i: int in order:
			tool.set_color(colors[i] if not colors.is_empty() else (paint.albedo_color if plain else Color.WHITE))
			tool.set_normal((at.basis * normals[i]).normalized())
			tool.set_uv(places[i] if i < places.size() else Vector2.ZERO)
			tool.add_vertex(at * points[i])
	var made := ArrayMesh.new()
	for tool: SurfaceTool in tools.values():
		tool.index()
		tool.generate_tangents()
		tool.commit(made)
	return made


static func _plain(rough: float) -> StandardMaterial3D:
	var step := 0.2 if rough < 0.3 else (0.4 if rough < 0.55 else 0.75)
	var key := "plain %.2f" % step
	if not _papers.has(key):
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = step
		_papers[key] = material
	return _papers[key]


## A picture that a script draws, on a flat piece of the prop.
func canvas(pixels: Vector2i, size: Vector2, at: Vector3, paint: Callable, glow := 0.12, parent: Node3D = self) -> SubViewport:
	var viewport := SubViewport.new()
	viewport.size = pixels
	viewport.disable_3d = true
	viewport.msaa_2d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var page := Node2D.new()
	page.name = "Page"
	page.draw.connect(func() -> void: paint.call(page))
	viewport.add_child(page)
	parent.add_child(viewport)
	var material := StandardMaterial3D.new()
	material.albedo_texture = viewport.get_texture()
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	material.roughness = 0.6
	if glow > 0.0:
		material.emission_enabled = true
		material.emission_texture = material.albedo_texture
		material.emission_energy_multiplier = glow
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = material
	part(quad, at, parent).name = "Sheet"
	return viewport


static func repaint(viewport: SubViewport) -> void:
	(viewport.get_node(^"Page") as Node2D).queue_redraw()
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


## Where the player looks on the flat sheet at `z` in front of this prop, in
## its own meters. Off to one side if they look elsewhere.
func pointed(z: float) -> Vector2:
	var player := visitor()
	if player == null:
		return Vector2.INF
	var from := to_local(player.camera.global_position)
	var way := global_basis.inverse() * -player.camera.global_basis.z
	if absf(way.z) < 0.001 or (z - from.z) / way.z < 0.0:
		return Vector2.INF
	var hit := from + way * (z - from.z) / way.z
	return Vector2(hit.x, hit.y)


func carried_id() -> String:
	var held := Hands.carried(self)
	return String(held.id) if held != null else ""


func wait(seconds: float) -> Signal:
	return get_tree().create_timer(seconds, false).timeout
