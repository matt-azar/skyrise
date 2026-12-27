class_name Office80Breaks
## Things the break room's machines share: printed labels, soft wrappers, joined
## meshes, steam, and the player's quarters.

const QUARTERS := "office80.quarters"

const STEAM := "shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float strength = 1.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float cloud(vec2 p) {
	vec2 i = floor(p); vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(floor(i + vec2(1, 0) + 0.5)), f.x), mix(hash(floor(i + vec2(0, 1) + 0.5)), hash(floor(i + vec2(1, 1) + 0.5)), f.x), f.y);
}
void vertex() {
	vec3 side = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	VERTEX = (inverse(mat3(MODEL_MATRIX)) * side) * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
}
void fragment() {
	float up = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0 + sin(up * 7.0 - TIME * 1.7) * 0.25 * up;
	float wisp = cloud(vec2(x * 2.2, up * 3.0 - TIME * 0.75)) * cloud(vec2(x * 4.0 + 7.0, up * 5.0 - TIME * 1.2));
	ALBEDO = vec3(0.92, 0.9, 0.86);
	ALPHA = clamp(wisp * 1.3 - 0.12, 0.0, 1.0) * smoothstep(1.0, 0.2, abs(x)) * smoothstep(0.0, 0.12, up) * smoothstep(1.0, 0.3, up) * 0.55 * strength;
}"

static var _prints: Dictionary[String, StandardMaterial3D] = {}
static var _steam: Shader
static var _fonts: Dictionary[String, Font] = {}


## A typeface for `_draw`. Drawn words turn into blocks once their font is let
## go of, so this holds on to it.
static func font(id: String) -> Font:
	if not _fonts.has(id):
		_fonts[id] = Lettering.font(id)
	return _fonts[id]


## Draws a control once and keeps the picture as a material, with proper
## mipmaps. `paint` makes the control; it is only called the first time.
static func printed(from: Node, id: String, size: Vector2i, paint: Callable, glow := 0.12, clear := false) -> StandardMaterial3D:
	if _prints.has(id):
		return _prints[id]
	var material := StandardMaterial3D.new()
	material.roughness = 0.6
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if clear:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		material.emission_enabled = true
		material.emission_energy_multiplier = glow
	_prints[id] = material
	if DisplayServer.get_name() != "headless":
		_print(from.get_tree(), material, size, paint.call() as Control, clear)
	return material


static func _print(tree: SceneTree, material: StandardMaterial3D, size: Vector2i, art: Control, clear: bool) -> void:
	var press := SubViewport.new()
	press.size = size
	press.disable_3d = true
	press.transparent_bg = clear
	press.render_target_update_mode = SubViewport.UPDATE_ONCE
	art.size = size
	press.add_child(art)
	tree.root.add_child.call_deferred(press)
	await tree.process_frame
	await RenderingServer.frame_post_draw
	var picture := press.get_texture().get_image()
	picture.generate_mipmaps()
	var texture := ImageTexture.create_from_image(picture)
	material.albedo_texture = texture
	if material.emission_enabled:
		material.emission_texture = texture
	press.queue_free()


## An upright picture facing +Z, showing part of a printed sheet.
static func picture(size: Vector2, part: Rect2, material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	tool.set_normal(Vector3.BACK)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		tool.set_uv(part.position + part.size * corner)
		tool.add_vertex(Vector3((corner.x - 0.5) * size.x, (0.5 - corner.y) * size.y, 0))
	return tool.commit()


## A picture bent around the front of a cup, mug or can.
static func wrap(radius_low: float, radius_high: float, height: float, from: float, to: float, part: Rect2, material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	var steps := 14
	for i: int in steps:
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var along := (i + corner.x) / steps
			var way := Vector3(sin(lerpf(from, to, along)), 0, cos(lerpf(from, to, along)))
			tool.set_uv(part.position + part.size * Vector2(along, corner.y))
			tool.set_normal(way)
			tool.add_vertex(way * lerpf(radius_high, radius_low, corner.y) + Vector3.UP * height * (1.0 - corner.y))
	return tool.commit()


## A sealed wrapper standing on its lower seam, printed on both sides. `full`
## below 1 lets the air out, `torn` opens the top.
static func wrapper(size: Vector3, part: Rect2, material: Material, full := 1.0, torn := false, soft := 0.55, grid := Vector2i(6, 9)) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	for side: float in [1.0, -1.0]:
		var group := 0 if side > 0.0 else 1
		var points: Array[Vector3] = []
		var spots: Array[Vector2] = []
		for j: int in grid.y + 1:
			for i: int in grid.x + 1:
				var at := Vector2(float(i) / grid.x, float(j) / grid.y)
				var up := 1.0 - at.y
				var swell := pow(sin(PI * at.x), soft)
				var seam := smoothstep(0.03, 0.2, up)
				if torn:
					seam = maxf(seam, 0.0)
					swell *= lerpf(1.0, 0.75, up)
				else:
					seam *= smoothstep(0.03, 0.2, at.y)
				var crease := 1.0 + 0.09 * sin(at.x * 17.0 + at.y * 9.0) + 0.07 * sin(at.y * 23.0 - at.x * 5.0)
				var depth := size.z * 0.5 * swell * seam * crease * full
				var sag := (1.0 - full) * 0.12 * size.y * up * (1.0 + 0.6 * sin(at.x * 7.0))
				var rim := size.y * 0.05 * sin(at.x * 21.0) if torn and j == 0 else 0.0
				points.append(Vector3((at.x - 0.5) * size.x * (1.0 - 0.06 * swell * seam), up * size.y - sag + rim, side * (depth + 0.0004)))
				spots.append(part.position + part.size * at)
		for j: int in grid.y:
			for i: int in grid.x:
				var a := j * (grid.x + 1) + i
				var b := a + grid.x + 1
				for index: int in ([a, a + 1, b + 1, a, b + 1, b] if side > 0.0 else [a, b + 1, a + 1, a, b, b + 1]):
					tool.set_smooth_group(group)
					tool.set_uv(spots[index])
					tool.add_vertex(points[index])
	tool.generate_normals()
	return tool.commit()


## Joins meshes into one, a surface for each material. `parts` holds pairs of
## a mesh and its Transform3D.
static func join(parts: Array) -> ArrayMesh:
	var batches: Dictionary[Material, Array] = {}
	for pair: Array in parts:
		var mesh := pair[0] as Mesh
		var place: Transform3D = pair[1]
		var turn := place.basis.inverse().transposed()
		for surface: int in mesh.get_surface_count():
			var from := Shapes.arrays_of(mesh, surface)
			var points: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = from[Mesh.ARRAY_NORMAL]
			var spots := PackedVector2Array()
			if from[Mesh.ARRAY_TEX_UV] != null:
				spots = from[Mesh.ARRAY_TEX_UV]
			if spots.size() != points.size():
				spots.resize(points.size())
			var order := PackedInt32Array()
			if from[Mesh.ARRAY_INDEX] != null:
				order = from[Mesh.ARRAY_INDEX]
			if order.is_empty():
				order = PackedInt32Array(range(points.size()))
			for i: int in points.size():
				normals[i] = (turn * normals[i]).normalized()
			var batch: Array = batches.get_or_add(mesh.surface_get_material(surface),
					[PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedInt32Array()])
			var first: int = batch[0].size()
			for i: int in order.size():
				order[i] += first
			batch[0].append_array(place * points)
			batch[1].append_array(normals)
			batch[2].append_array(spots)
			batch[3].append_array(order)
	var joined := ArrayMesh.new()
	for material: Material in batches:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = batches[material][0]
		arrays[Mesh.ARRAY_NORMAL] = batches[material][1]
		arrays[Mesh.ARRAY_TEX_UV] = batches[material][2]
		arrays[Mesh.ARRAY_INDEX] = batches[material][3]
		joined.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		joined.surface_set_material(joined.get_surface_count() - 1, material)
	return joined


## Rounds a path off, for handles and wire.
static func curve(points: Array[Vector3], steps := 5) -> PackedVector3Array:
	var path := PackedVector3Array()
	for i: int in points.size() - 1:
		for k: int in steps:
			path.append(points[i].cubic_interpolate(points[i + 1], points[maxi(i - 1, 0)], points[mini(i + 2, points.size() - 1)], float(k) / steps))
	path.append(points[-1])
	return path


static func at(x: float, y: float, z: float, turn := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(turn), Vector3(x, y, z))


## A wisp of steam rising from `place`. Set "strength" with `steam_level`.
static func steam(parent: Node3D, place: Vector3, size := Vector2(0.09, 0.2)) -> MeshInstance3D:
	if _steam == null:
		_steam = Shader.new()
		_steam.code = STEAM
	var material := ShaderMaterial.new()
	material.shader = _steam
	var mesh := QuadMesh.new()
	mesh.size = size
	mesh.center_offset = Vector3(0, size.y / 2.0, 0)
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = place
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 9.0
	parent.add_child(node)
	return node


static func steam_level(node: MeshInstance3D, amount: float) -> void:
	node.visible = amount > 0.02
	((node.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter(&"strength", amount)


# Quarters are only a number, so buying something never needs a free hand.

static func quarters() -> int:
	return int(Facts.value(QUARTERS, 0))


static func add_quarters(count: int) -> void:
	Facts.put(QUARTERS, maxi(quarters() + count, 0))


static func purse() -> String:
	var count := quarters()
	return "You have no change." if count == 0 else "You have %d quarter%s." % [count, "" if count == 1 else "s"]


## Moves what the player carries from their hand to a place, such as under a
## tap, and keeps them still. Call `withdraw` with the pose this returns.
static func reach(player: Player, place: Transform3D, seconds := 0.3) -> Transform3D:
	var item := Hands.of(player).item
	var home := item.pose
	player.frozen = true
	await _pose(item, player.camera.global_transform.affine_inverse() * place, seconds)
	return home


static func withdraw(player: Player, home: Transform3D, seconds := 0.3) -> void:
	player.frozen = false
	var item := Hands.of(player).item
	if item != null:
		await _pose(item, home, seconds)


static func _pose(item: Held, to: Transform3D, seconds: float) -> void:
	var from := item.pose
	var move := item.create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_method(func(amount: float) -> void:
		item.pose = from.interpolate_with(to, amount)
		item.transform = item.pose, 0.0, 1.0, seconds)
	await move.finished


## Reads a list in data/office80/<file>.json.
static func table(file: String) -> Dictionary:
	return Building.read_json("res://data/office80/%s.json" % file)
