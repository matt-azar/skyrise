class_name CasinoNeonLook
## Builds glass tubes and what they light, from data/casino_neon.json or from the player's own
## bends. Every sign is one mesh of tubes and one of glow, whatever it does.

const DATA := "res://data/casino_neon.json"
const TUBE := preload("res://game/props/casino/neon_tube.gdshader")
const HALO := preload("res://game/props/casino/neon_halo.gdshader")
const WASH := preload("res://game/props/casino/neon_wash.gdshader")
const MOTHS := preload("res://game/props/casino/neon_moths.gdshader")
const RADIUS := 0.011
const SIDES := 6

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(DATA)
	return _data


## Collects tubes, then makes two meshes of them.
class Glass:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var marks := PackedVector2Array()
	var halo_points := PackedVector3Array()
	var halo_colors := PackedColorArray()
	var halo_marks := PackedVector2Array()
	var halo_across := PackedVector2Array()
	## All that share their power.
	var paints: Array[ShaderMaterial] = []

	## `line` is in x and y. `behind` is how far back the glow lies, and 0 leaves it out.
	func add(line: PackedVector2Array, z: float, gas: Color, mask := 1048575, nervous := 0.0, behind := 0.028, radius := RADIUS, wide := 0.15) -> void:
		var path := PackedVector3Array()
		for point: Vector2 in line:
			path.append(Vector3(point.x, point.y, z))
		var arrays := Shapes.arrays_of(Shapes.tube(path, radius, null, SIDES))
		var made: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var mark := Vector2(mask, nervous)
		points.append_array(made)
		normals.append_array(arrays[Mesh.ARRAY_NORMAL])
		for i: int in made.size():
			colors.append(gas)
			marks.append(mark)
		if behind > 0.0:
			_glow(line, z - behind, gas, mark, wide)

	func _glow(line: PackedVector2Array, z: float, gas: Color, mark: Vector2, wide: float) -> void:
		var last := line.size() - 1
		var rows: Array[PackedVector3Array] = []
		var closed := line[0].distance_to(line[last]) < 0.03
		for i: int in line.size():
			var back := line[i] - line[i - 1] if i > 0 else line[1] - line[0]
			var ahead := line[i + 1] - line[i] if i < last else back
			var along := (back.normalized() + ahead.normalized())
			along = along.normalized() if along.length() > 0.35 else back.normalized()
			var side := along.orthogonal() * wide
			var row := PackedVector3Array()
			for k: int in 3:
				var at := line[i] + side * (k - 1)
				row.append(Vector3(at.x, at.y, z))
			rows.append(row)
		if not closed: # Fade out past the ends.
			for end: int in 2:
				var tip := line[0] if end == 0 else line[last]
				var out := (tip - (line[1] if end == 0 else line[last - 1])).normalized() * wide
				var row := PackedVector3Array()
				var from := rows[0] if end == 0 else rows[-1]
				for k: int in 3:
					row.append(from[k] + Vector3(out.x, out.y, 0))
				if end == 0:
					rows.insert(0, row)
				else:
					rows.append(row)
		for i: int in rows.size() - 1:
			var ends := Vector2(1.0 if not closed and i == 0 else 0.0, 1.0 if not closed and i == rows.size() - 2 else 0.0)
			for k: int in 2:
				for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
					halo_points.append(rows[i + corner.x][k + corner.y])
					halo_colors.append(gas)
					halo_marks.append(mark)
					halo_across.append(Vector2(k + corner.y - 1, ends[corner.x]))

	func build(parent: Node3D, steps := 0, rate := 0.0) -> void:
		if points.is_empty():
			return
		var solid := _surface(points, colors, marks)
		solid[Mesh.ARRAY_NORMAL] = normals
		_place(parent, "Tubes", solid, TUBE, steps, rate)
		if not halo_points.is_empty():
			var soft := _surface(halo_points, halo_colors, halo_marks)
			soft[Mesh.ARRAY_TEX_UV2] = halo_across
			_place(parent, "Halo", soft, HALO, steps, rate)

	func _surface(at: PackedVector3Array, tint: PackedColorArray, mark: PackedVector2Array) -> Array:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = at
		arrays[Mesh.ARRAY_COLOR] = tint
		arrays[Mesh.ARRAY_TEX_UV] = mark
		return arrays

	func _place(parent: Node3D, id: String, arrays: Array, shader: Shader, steps: int, rate: float) -> void:
		var paint := ShaderMaterial.new()
		paint.shader = shader
		paint.set_shader_parameter(&"steps", steps)
		paint.set_shader_parameter(&"rate", rate)
		paint.set_shader_parameter(&"power", 0.0)
		paints.append(paint)
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, paint)
		var node := MeshInstance3D.new()
		node.name = id
		node.mesh = mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		parent.add_child(node)

	func power(now: float) -> void:
		for paint: ShaderMaterial in paints:
			paint.set_shader_parameter(&"power", now)

	func show_groups(mask: int) -> void:
		for paint: ShaderMaterial in paints:
			paint.set_shader_parameter(&"shown", mask)


static func line_of(flat: Array) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i: int in range(0, flat.size() - 1, 2):
		line.append(Vector2(flat[i], flat[i + 1]))
	return line


## The corners of a bent tube: straight lengths with a turn in degrees between each two.
static func trace(lengths: Array, turns: Array, start: float) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2.ZERO])
	var way := deg_to_rad(start)
	for i: int in lengths.size():
		out.append(out[-1] + Vector2.from_angle(way) * float(lengths[i]))
		if i < turns.size():
			way += deg_to_rad(float(turns[i]))
	return out


## Rounds the corners, as glass has to be.
static func bent(corners: PackedVector2Array, most := 0.05) -> PackedVector2Array:
	var out := PackedVector2Array([corners[0]])
	for i: int in range(1, corners.size() - 1):
		var back := corners[i - 1] - corners[i]
		var ahead := corners[i + 1] - corners[i]
		var turn := absf(PI - absf(back.angle_to(ahead)))
		if turn < 0.03:
			out.append(corners[i])
			continue
		var room := minf(back.length(), ahead.length()) * 0.48
		var reach := minf(room, most if turn > 1.4 else 0.1)
		var a := corners[i] + back.normalized() * reach
		var c := corners[i] + ahead.normalized() * reach
		var steps := 2 + roundi(turn * 3.0)
		for k: int in steps + 1:
			var t := float(k) / steps
			out.append(a.lerp(corners[i], t).lerp(corners[i].lerp(c, t), t))
	out.append(corners[-1])
	return out


static func centered(line: PackedVector2Array) -> PackedVector2Array:
	var box := Rect2(line[0], Vector2.ZERO)
	for point: Vector2 in line:
		box = box.expand(point)
	var out := PackedVector2Array()
	for point: Vector2 in line:
		out.append(point - box.get_center())
	return out


## Soft color on the ground, `size` wide and deep.
static func wash(parent: Node3D, at: Vector3, size: Vector2, color: Color) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = WASH
	paint.set_shader_parameter(&"color", color)
	var flat := PlaneMesh.new()
	flat.size = size
	flat.material = paint
	var node := MeshInstance3D.new()
	node.name = "Wash"
	node.mesh = flat
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	parent.add_child(node)
	return paint


## A few moths that never get anywhere.
static func moths(parent: Node3D, at: Vector3, count: int, seed_ := 7) -> MultiMeshInstance3D:
	var paint := ShaderMaterial.new()
	paint.shader = MOTHS
	var wings := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var a := 0.016
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(0, 0, -a), Vector3(a, 0, -a * 0.8), Vector3(0, 0, a * 0.6), Vector3(0, 0, -a), Vector3(0, 0, a * 0.6), Vector3(-a, 0, -a * 0.8)])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	wings.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	wings.surface_set_material(0, paint)
	var luck := RandomNumberGenerator.new()
	luck.seed = seed_
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = wings
	many.instance_count = count
	for i: int in count:
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(luck.randf_range(-0.7, 0.7), luck.randf_range(-0.3, 0.3), 0)))
		many.set_instance_custom_data(i, Color(luck.randf(), luck.randf(), luck.randf(), luck.randf()))
	var node := MultiMeshInstance3D.new()
	node.name = "Moths"
	node.multimesh = many
	node.position = at
	node.custom_aabb = AABB(Vector3(-2, -1.5, -1.5), Vector3(4, 3, 3))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 12.0
	parent.add_child(node)
	return node
