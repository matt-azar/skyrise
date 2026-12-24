extends RefCounted
## Shared pieces of the magic shop and the grotto: pictures cut from the printed
## sheets, meshes joined to draw as one, white gloves and small effects.

const WAND := &"mall_magic_wand" # Things the good wand does something to.
const FESTIVE := &"mall_magic_festive" # Things that light up with the string of lights.
const SHEET := "res://art/textures/mall_magic_%s.jpg"

## Every plain paint in one: its color and glow are in the points' colors, and
## its roughness and metal where a picture would go. So a joined shape draws once.
const PAINTED := "shader_type spatial;
varying vec3 tint;
void vertex() { tint = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb)); }
void fragment() {
	ALBEDO = tint;
	ROUGHNESS = UV.x;
	METALLIC = UV.y;
	EMISSION = tint * COLOR.a * 8.0;
}"

static var _painted: ShaderMaterial
static var _papers: Dictionary[String, StandardMaterial3D] = {}
static var _glove: Mesh


## Builds one mesh out of many shapes, a surface for each material. The points
## are worked out here, because reading them back from finished meshes stalls
## the graphics card while a floor loads.
class Join:
	var _batches: Dictionary[Material, Batch] = {}

	func add(mesh: Mesh, at := Vector3.ZERO, turn := Vector3.ZERO, size := Vector3.ONE) -> Join:
		var where := Transform3D(Basis.from_euler(turn) * Basis.from_scale(size), at)
		for surface: int in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface)
			var batch := _batch(mesh.surface_get_material(surface))
			var first := batch.points.size()
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			batch.points.append_array(where * points)
			var normals := where.basis.inverse().transposed()
			for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array:
				batch.normals.append((normals * normal).normalized())
			if arrays[Mesh.ARRAY_TEX_UV] != null and not batch.painted:
				batch.patches.append_array(arrays[Mesh.ARRAY_TEX_UV])
			batch.fill()
			if arrays[Mesh.ARRAY_INDEX] == null:
				batch.indices.append_array(PackedInt32Array(range(first, batch.points.size())))
			else:
				for index: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
					batch.indices.append(first + index)
		return self

	func _batch(material: Material) -> Batch:
		var plain := material as StandardMaterial3D
		if plain == null or plain.albedo_texture != null or plain.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED \
				or plain.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED or plain.normal_enabled \
				or plain.cull_mode != BaseMaterial3D.CULL_BACK or plain.clearcoat_enabled:
			if not _batches.has(material):
				_batches[material] = Batch.new()
			return _batches[material]
		var paint := preload("res://game/props/mall/magic/kit.gd").painted()
		if not _batches.has(paint):
			_batches[paint] = Batch.new()
			_batches[paint].painted = true
		var batch := _batches[paint]
		batch.tint = plain.albedo_color
		batch.tint.a = plain.emission_energy_multiplier / 8.0 if plain.emission_enabled else 0.0
		batch.finish = Vector2(plain.roughness, plain.metallic)
		return batch

	func box(size: Vector3, at: Vector3, paint: String, turn := Vector3.ZERO) -> Join:
		return _faces(size, 0.0, at, paint, turn)

	func rounded(size: Vector3, radius: float, at: Vector3, paint: String, turn := Vector3.ZERO) -> Join:
		return _faces(size, minf(radius, size[size.min_axis_index()] * 0.499), at, paint, turn)

	## Six grids of points, pushed out to `radius` around a smaller box.
	func _faces(size: Vector3, radius: float, at: Vector3, paint: String, turn: Vector3) -> Join:
		var batch := _batch(Blocks.material(paint))
		var where := Transform3D(Basis.from_euler(turn), at)
		var half := size / 2.0
		var inner := half - Vector3.ONE * radius
		var steps: Array[Vector2] = [Vector2(-1, 0), Vector2(1, 0)] # Of the box, and of the radius.
		if radius > 0.0:
			steps = [Vector2(-1, -1), Vector2(-1, -0.414), Vector2(-1, 0), Vector2(1, 0), Vector2(1, 0.414), Vector2(1, 1)]
		for axis: int in 3:
			for side: float in [-1.0, 1.0]:
				var rows: Array[Array] = []
				for up: Vector2 in steps:
					var row: Array[int] = []
					for along: Vector2 in steps:
						var core := Vector3.ZERO
						core[axis] = side * inner[axis]
						core[(axis + 1) % 3] = along.x * inner[(axis + 1) % 3]
						core[(axis + 2) % 3] = up.x * inner[(axis + 2) % 3]
						var way := Vector3.ZERO
						way[axis] = side
						way[(axis + 1) % 3] = along.y
						way[(axis + 2) % 3] = up.y
						way = way.normalized()
						row.append(batch.put(where * (core + way * radius), where.basis * way))
					rows.append(row)
				_weave(batch, rows, where.basis * (Vector3.RIGHT * side if axis == 0 else (Vector3.UP * side if axis == 1 else Vector3.BACK * side)))
		return self

	func ball(size: Vector3, at: Vector3, paint: String, turn := Vector3.ZERO) -> Join:
		var batch := _batch(Blocks.material(paint))
		var where := Transform3D(Basis.from_euler(turn), at)
		var around := 14 if size[size.max_axis_index()] > 0.04 else 8
		var rows: Array[Array] = []
		for i: int in around / 2 + 1:
			var low := PI * i / (around / 2) - PI / 2.0
			var row: Array[int] = []
			for k: int in around + 1:
				var way := Vector3(sin(TAU * k / around) * cos(low), sin(low), cos(TAU * k / around) * cos(low))
				row.append(batch.put(where * (way * size / 2.0), (where.basis * (way / size)).normalized()))
			rows.append(row)
		_weave(batch, rows)
		return self

	func cylinder(radius: float, height: float, at: Vector3, paint: String, turn := Vector3.ZERO) -> Join:
		return _spin([Vector2(0, -height / 2.0), Vector2(radius, -height / 2.0), Vector2(radius, height / 2.0), Vector2(0, height / 2.0)], Transform3D(Basis.from_euler(turn), at), paint, 20 if radius > 0.02 else 8)

	func lathe(outline: Array[Vector2], at: Vector3, paint: String, sides := 20, turn := Vector3.ZERO) -> Join:
		return _spin(outline, Transform3D(Basis.from_euler(turn), at), paint, sides)

	## Corners sharper than about 40 degrees stay sharp.
	func _spin(outline: Array[Vector2], where: Transform3D, paint: String, sides: int) -> Join:
		var batch := _batch(Blocks.material(paint))
		var flat: Array[Vector2] = []
		for i: int in outline.size() - 1:
			var along := outline[i + 1] - outline[i]
			flat.append(Vector2(along.y, -along.x).normalized())
		for i: int in flat.size():
			var ends: Array[Vector2] = [flat[i], flat[i]]
			if i > 0 and flat[i].dot(flat[i - 1]) > 0.76:
				ends[0] = (flat[i] + flat[i - 1]).normalized()
			if i < flat.size() - 1 and flat[i].dot(flat[i + 1]) > 0.76:
				ends[1] = (flat[i] + flat[i + 1]).normalized()
			var rows: Array[Array] = []
			for end: int in 2:
				var row: Array[int] = []
				for k: int in sides + 1:
					var way := Vector3(sin(TAU * k / sides), 0, cos(TAU * k / sides))
					row.append(batch.put(where * (way * outline[i + end].x + Vector3.UP * outline[i + end].y), where.basis * (way * ends[end].x + Vector3.UP * ends[end].y)))
				rows.append(row)
			_weave(batch, rows)
		return self

	func tube(path: Array[Vector3], radius: float, paint: String, sides := 8) -> Join:
		var batch := _batch(Blocks.material(paint))
		var rows: Array[Array] = []
		var across := Vector3.ZERO
		for i: int in path.size():
			var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
			if across == Vector3.ZERO:
				across = along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
			across = (across - along * across.dot(along)).normalized()
			var up := across.cross(along).normalized()
			var row: Array[int] = []
			for k: int in sides + 1:
				var way := across * cos(TAU * k / sides) + up * sin(TAU * k / sides)
				row.append(batch.put(path[i] + way * radius, way))
			rows.append(row)
			if i == 0 or i == path.size() - 1: # A flat end.
				var out := -along if i == 0 else along
				var cap: Array[int] = []
				var hub: Array[int] = []
				for k: int in sides + 1:
					cap.append(batch.put(batch.points[row[k]], out))
					hub.append(batch.put(path[i], out))
				_weave(batch, [cap, hub])
		_weave(batch, rows)
		return self

	## One picture cut from a printed sheet, facing +Z.
	func paste(size: Vector2, sheet: Material, grid: Vector2i, cell: int, at := Vector3.ZERO, turn := Vector3.ZERO) -> Join:
		var batch := _batch(sheet)
		var where := Transform3D(Basis.from_euler(turn), at)
		var from := Vector2(cell % grid.x, cell / grid.x)
		var corners: Array[int] = []
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			corners.append(batch.put(where * Vector3((corner.x - 0.5) * size.x, (0.5 - corner.y) * size.y, 0), where.basis.z))
			batch.patches[-1] = (from + corner) / Vector2(grid)
		_weave(batch, [[corners[0], corners[1]], [corners[3], corners[2]]])
		return self

	## Fills the squares between rows of points, facing the way their normals do.
	static func _weave(batch: Batch, rows: Array[Array], out := Vector3.ZERO) -> void:
		for i: int in rows.size() - 1:
			for k: int in (rows[i] as Array).size() - 1:
				var a: int = rows[i][k]
				var b: int = rows[i][k + 1]
				var c: int = rows[i + 1][k + 1]
				var d: int = rows[i + 1][k]
				var face := (batch.points[c] - batch.points[a]).cross(batch.points[d] - batch.points[b])
				var way := out if out != Vector3.ZERO else batch.normals[a] + batch.normals[b] + batch.normals[c] + batch.normals[d]
				# Godot's front faces wind clockwise.
				batch.indices.append_array(PackedInt32Array([a, c, b, a, d, c] if face.dot(way) > 0.0 else [a, b, c, a, c, d]))

	func done() -> ArrayMesh:
		var made := ArrayMesh.new()
		for material: Material in _batches:
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = _batches[material].points
			arrays[Mesh.ARRAY_NORMAL] = _batches[material].normals
			arrays[Mesh.ARRAY_TEX_UV] = _batches[material].patches
			if _batches[material].painted:
				arrays[Mesh.ARRAY_COLOR] = _batches[material].tints
			arrays[Mesh.ARRAY_INDEX] = _batches[material].indices
			made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			made.surface_set_material(made.get_surface_count() - 1, material)
		return made


class Batch:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var patches := PackedVector2Array()
	var indices := PackedInt32Array()
	var tints := PackedColorArray()
	var painted := false
	var tint := Color.WHITE
	var finish := Vector2.ZERO # Roughness and metal.

	## Evens up the lists after points were added in bulk.
	func fill() -> void:
		var from := patches.size()
		patches.resize(points.size())
		if painted:
			for i: int in range(from, points.size()):
				patches[i] = finish
				tints.append(tint)

	func put(point: Vector3, normal: Vector3) -> int:
		points.append(point)
		normals.append(normal)
		patches.append(finish)
		if painted:
			tints.append(tint)
		return points.size() - 1


## The material of a printed sheet. `glow` keeps it readable in the dark.
static func painted() -> ShaderMaterial:
	if _painted == null:
		_painted = ShaderMaterial.new()
		_painted.shader = Shader.new()
		_painted.shader.code = PAINTED
	return _painted


static func paper(sheet: String, glow := 0.1) -> StandardMaterial3D:
	var key := "%s %s" % [sheet, glow]
	if not _papers.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(SHEET % sheet) as Texture2D
		made.roughness = 0.55
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if glow > 0.0:
			made.emission_enabled = true
			made.emission_texture = made.albedo_texture
			made.emission_energy_multiplier = glow
		_papers[key] = made
	return _papers[key]


## One picture of a sheet with `grid` columns and rows, facing +Z.
static func picture(size: Vector2, sheet: String, grid: Vector2i, cell: int, glow := 0.1) -> ArrayMesh:
	return Join.new().paste(size, paper(sheet, glow), grid, cell).done()


## A white glove with nobody in it, palm down, fingers toward -Z. 18 cm long.
static func glove() -> Mesh:
	if _glove == null:
		var join := Join.new()
		var white := "#f6f2ea r0.8"
		join.rounded(Vector3(0.085, 0.034, 0.09), 0.016, Vector3(0, 0, 0), white)
		for i: int in 4:
			var x := -0.032 + i * 0.0215
			var long: float = [0.068, 0.084, 0.08, 0.06][i]
			join.tube([Vector3(x, 0.002, -0.035), Vector3(x * 1.15, 0.006, -0.045 - long * 0.5), Vector3(x * 1.2, -0.006, -0.045 - long)], 0.0098, white)
		join.tube([Vector3(0.036, -0.002, 0.02), Vector3(0.062, -0.004, -0.01), Vector3(0.068, -0.01, -0.042)], 0.0108, white)
		join.lathe([Vector2(0.036, 0.0), Vector2(0.041, 0.004), Vector2(0.036, 0.03), Vector2(0.0, 0.03)], Vector3.ZERO, white)
		join.cylinder(0.036, 0.03, Vector3(0, 0, 0.058), white, Vector3(PI / 2.0, 0, 0))
		_glove = join.done()
	return _glove


## A silk hat standing on its brim, about 13 cm across at the crown.
static func hat(ribbon := "#a8282c r0.6") -> ArrayMesh:
	var join := Join.new()
	join.lathe([Vector2(0.066, 0.004), Vector2(0.112, 0.0), Vector2(0.118, 0.008), Vector2(0.112, 0.012), Vector2(0.076, 0.012),
			Vector2(0.074, 0.05), Vector2(0.084, 0.135), Vector2(0.08, 0.14), Vector2(0.0, 0.14)], Vector3.ZERO, "#17171c r0.35")
	join.lathe([Vector2(0.0, 0.11), Vector2(0.068, 0.11), Vector2(0.066, 0.004)], Vector3.ZERO, "#50222e r0.9") # The lining.
	join.lathe([Vector2(0.0775, 0.013), Vector2(0.0765, 0.04)], Vector3.ZERO, ribbon)
	return join.done()


## A burst of small stars.
static func sparkle(parent: Node3D, at: Vector3, color := Color("ffd27a"), amount := 26, speed := 0.9) -> void:
	var burst := CPUParticles3D.new()
	var bit := QuadMesh.new()
	bit.size = Vector2(0.014, 0.014)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	bit.material = material
	burst.mesh = bit
	burst.amount = amount
	burst.lifetime = 0.9
	burst.one_shot = true
	burst.explosiveness = 0.9
	burst.direction = Vector3.UP
	burst.spread = 100.0
	burst.initial_velocity_min = speed * 0.4
	burst.initial_velocity_max = speed
	burst.gravity = Vector3(0, -1.6, 0)
	burst.scale_amount_min = 0.4
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(burst)
	burst.position = at
	burst.finished.connect(burst.queue_free)
	burst.emitting = true


static func player_of(node: Node) -> Player:
	return node.get_tree().get_first_node_in_group(&"player") as Player


## The camera the player sees through.
static func eyes(node: Node) -> Camera3D:
	var player := player_of(node)
	return player.camera if player != null else node.get_viewport().get_camera_3d()


## How far the player's eyes are, or a very long way if there are none.
static func distance(node: Node3D) -> float:
	var camera := eyes(node)
	return camera.global_position.distance_to(node.global_position) if camera != null else 1000.0


## Which of three things a key or button picks: 0 to 2, or -1.
static func one_of_three(event: InputEvent) -> int:
	var number := Captions.picked(event)
	if number >= 0:
		return number if number < 3 else -1
	for i: int in 3:
		if event.is_action_pressed([&"left", &"forward", &"right"][i]):
			return i
	return -1
