class_name StudyKit
## Shapes the study tables share: stones, moss and the way a mouse points.

static var _rock: StandardMaterial3D


## Paint for meshes with colored vertices, over the grain of real stone.
static func rock() -> StandardMaterial3D:
	if _rock == null:
		_rock = StandardMaterial3D.new()
		_rock.vertex_color_use_as_albedo = true
		_rock.vertex_color_is_srgb = true
		_rock.roughness = 0.92
		_rock.normal_enabled = true
		_rock.normal_texture = load("res://art/textures/stone_dark/normal.jpg") as Texture2D
		_rock.normal_scale = 1.4
		_rock.uv1_triplanar = true
		_rock.uv1_scale = Vector3.ONE * 5.0
	return _rock


## A weathered stone with a flat underside, `radii` from its middle. Moss grows
## where it faces up, more of it as `mossy` goes from 0 to 1.
static func stone(radii: Vector3, seed_number: int, color: Color, moss := Color("4d6a30"), mossy := 0.4, rings := 22, sides := 32) -> ArrayMesh:
	var bumps := FastNoiseLite.new()
	bumps.seed = seed_number
	bumps.frequency = 0.9
	bumps.fractal_octaves = 4
	var points := PackedVector3Array()
	for i: int in rings + 1:
		var tall := PI * i / rings
		for side: int in sides:
			var way := Vector3(sin(tall) * cos(TAU * side / sides), cos(tall), sin(tall) * sin(TAU * side / sides))
			var out := 1.0 + bumps.get_noise_3dv(way) * 0.42 - absf(bumps.get_noise_3dv(way * 2.1 + Vector3.ONE * 5.0)) * 0.3
			var point := way * out * radii
			point.y = maxf(point.y, -radii.y * 0.25)
			points.append(point)
	return grid_mesh(points, rings + 1, sides, true, func(point: Vector3, normal: Vector3) -> Color:
		var spots := bumps.get_noise_3dv(point / radii * 3.5 + Vector3.ONE * 11.0)
		var paint := color.lightened(maxf(spots, 0.0) * 0.35).darkened(maxf(-spots, 0.0) * 0.5)
		var green := smoothstep(1.0 - mossy, 1.12 - mossy * 0.75, normal.y + spots * 0.7)
		return paint.lerp(moss.lightened(maxf(spots, 0.0) * 0.3), green), rock())


## Joins rows of points into a smooth surface. `paint` gets each point and its
## normal and returns its color. With `closed`, each row runs round to its start.
static func grid_mesh(points: PackedVector3Array, rows: int, columns: int, closed: bool, paint: Callable, material: Material) -> ArrayMesh:
	var normals := PackedVector3Array()
	normals.resize(points.size())
	var indices := PackedInt32Array()
	for row: int in rows - 1:
		for column: int in columns if closed else columns - 1:
			var a := row * columns + column
			var b := row * columns + (column + 1) % columns
			for corner: Array in [[a, b + columns, b], [a, a + columns, b + columns]]:
				indices.append_array(PackedInt32Array(corner))
				var face: Vector3 = (points[corner[2]] - points[corner[0]]).cross(points[corner[1]] - points[corner[0]])
				for index: int in corner:
					normals[index] += face
	var colors := PackedColorArray()
	for i: int in points.size():
		normals[i] = normals[i].normalized() if normals[i].length_squared() > 0.0 else Vector3.UP
		colors.append(paint.call(points[i], normals[i]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.surface_set_material(0, material)
	return made


## The ray under the mouse, in the space of a prop: where it starts and its way.
static func pointer(from: Node3D, at: Vector2) -> Array[Vector3]:
	var camera := from.get_viewport().get_camera_3d()
	var home := from.global_transform.affine_inverse()
	return [home * camera.project_ray_origin(at), (home.basis * camera.project_ray_normal(at)).normalized()]


## Hides the arrow while a tool in the player's hand stands in for it.
static func hide_arrow() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


## Many small still parts drawn as one mesh for each material.
class Weld:
	var _tools: Dictionary[String, SurfaceTool] = {}

	func add(mesh: Mesh, at: Transform3D, material: String) -> void:
		if (mesh is ArrayMesh) and (mesh as ArrayMesh).surface_get_array_index_len(0) == 0:
			# Parts with and without shared corners do not mix.
			var shared := SurfaceTool.new()
			shared.create_from(mesh, 0)
			shared.index()
			mesh = shared.commit()
		if not _tools.has(material):
			_tools[material] = SurfaceTool.new()
			_tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[material].append_from(Shapes.loose(mesh), 0, at)

	func box(size: Vector3, at: Vector3, material: String, turn := Vector3.ZERO) -> void:
		var mesh := BoxMesh.new()
		mesh.size = size
		add(mesh, Transform3D(Basis.from_euler(turn), at), material)

	## A square bar between two points.
	func bar(from: Vector3, to: Vector3, thick: float, material: String) -> void:
		var mesh := BoxMesh.new()
		mesh.size = Vector3(thick, thick, from.distance_to(to))
		var up := Vector3.UP if absf((to - from).normalized().y) < 0.98 else Vector3.RIGHT
		add(mesh, Transform3D(Basis.looking_at(to - from, up), (from + to) / 2.0), material)

	func finish() -> ArrayMesh:
		var made := ArrayMesh.new()
		for material: String in _tools:
			_tools[material].commit(made)
			made.surface_set_material(made.get_surface_count() - 1, Blocks.material(material))
		return made
