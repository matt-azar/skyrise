class_name HospitalLab
## Glassware, liquids and small still things for the hospital's laboratory.

const SLATE := "#23262a r0.35"
const STEEL := "#b9bcbc r0.28 m0.85"
const BRASS := "#b58a3e r0.32 m0.85"
const COBALT := "#17307f r0.22"
const COBALT_GLASS := "#1b3fb0 r0.08 a0.75"
const ENAMEL := "#ece9de r0.22"
const RUBBER := "#7a3a26 r0.8"
const BLACK := "#1c1a19 r0.7"
const CORK := "#a87a4c r0.95"
const PAPER := "#ece4cc r0.9"
const INK := Color("2a2622")
const BLUE_INK := Color("25356b")

## Outlines of [radius, height] in meters, for glass and for what is in it.
const CONE: Array[Vector2] = [Vector2(0, 0), Vector2(0.044, 0), Vector2(0.049, 0.005), Vector2(0.047, 0.014), Vector2(0.018, 0.088), Vector2(0.015, 0.1), Vector2(0.015, 0.122), Vector2(0.019, 0.127)]
const ROUND: Array[Vector2] = [Vector2(0, 0), Vector2(0.02, 0.004), Vector2(0.038, 0.018), Vector2(0.047, 0.04), Vector2(0.045, 0.062), Vector2(0.033, 0.08), Vector2(0.017, 0.092), Vector2(0.013, 0.1), Vector2(0.013, 0.14), Vector2(0.017, 0.144)]
const BEAKER: Array[Vector2] = [Vector2(0, 0), Vector2(0.034, 0), Vector2(0.038, 0.004), Vector2(0.038, 0.1), Vector2(0.042, 0.106)]
const TEST_TUBE: Array[Vector2] = [Vector2(0, 0), Vector2(0.004, 0.0008), Vector2(0.0072, 0.004), Vector2(0.008, 0.008), Vector2(0.008, 0.098), Vector2(0.0096, 0.1)]
const BOTTLE: Array[Vector2] = [Vector2(0, 0), Vector2(0.027, 0), Vector2(0.03, 0.004), Vector2(0.03, 0.082), Vector2(0.026, 0.092), Vector2(0.013, 0.1), Vector2(0.012, 0.116), Vector2(0.016, 0.118), Vector2(0.016, 0.126)]


static func shader(file: String) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://game/props/hospital/lab_%s.gdshader" % file) as Shader
	return made


static func glass(outline: Array[Vector2], size := 1.0, material := "glass", sides := 20) -> ArrayMesh:
	return Shapes.lathe(PackedVector2Array(_sized(outline, size, 0.0)), Blocks.material(material), sides)


## What is in a glass: a body that is cut off flat at the shader's `level`, in meters.
static func liquid(outline: Array[Vector2], size: float, color: Color, level: float) -> MeshInstance3D:
	var look := shader("liquid")
	look.set_shader_parameter(&"color", color)
	look.set_shader_parameter(&"level", level)
	var node := MeshInstance3D.new()
	node.mesh = Shapes.lathe(PackedVector2Array(_sized(outline, size, 0.0016)), null, 20)
	node.material_override = look
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node


static func _sized(outline: Array[Vector2], size: float, inside: float) -> Array[Vector2]:
	var made: Array[Vector2] = []
	for point: Vector2 in outline:
		made.append(Vector2(maxf(point.x * size - inside, 0.0), point.y * size + (inside if point.y == 0.0 else 0.0)))
	return made


## A round pipe whose UV.x goes round it and UV.y counts meters along it, for shaders.
static func pipe(path: PackedVector3Array, radius: float, material: Material, sides := 8) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var spots := PackedVector2Array()
	var indices := PackedInt32Array()
	var along := 0.0
	var across := Vector3.ZERO
	for i: int in path.size():
		var way := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		if i == 0:
			across = way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
		else:
			along += path[i].distance_to(path[i - 1])
			across = (across - way * across.dot(way)).normalized()
		var up := across.cross(way)
		for side: int in sides + 1:
			var angle := TAU * side / sides
			var normal := across * cos(angle) + up * sin(angle)
			points.append(path[i] + normal * radius)
			normals.append(normal)
			spots.append(Vector2(float(side) / sides, along))
			if i > 0 and side > 0:
				var b := i * (sides + 1) + side
				var a := b - sides - 1
				indices.append_array(PackedInt32Array([a - 1, b - 1, a, a, b - 1, b]))
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_NORMAL] = normals
	surface[Mesh.ARRAY_TEX_UV] = spots
	surface[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	mesh.surface_set_material(0, material)
	return mesh


static func helix(from: Vector3, radius: float, tall: float, turns: float, steps := 14) -> PackedVector3Array:
	var path := PackedVector3Array()
	for i: int in int(turns * steps) + 1:
		var part := i / (turns * steps)
		path.append(from + Vector3(cos(part * turns * TAU) * radius, part * tall, sin(part * turns * TAU) * radius))
	return path


## Joins still parts into one mesh with a surface for each material. `parts` are
## [mesh, place] with a Transform3D or a Vector3.
static func joined(parts: Array[Array]) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for piece: Array in parts:
		var mesh := Shapes.loose(piece[0] as Mesh)
		var material: Material = (piece[0] as Mesh).surface_get_material(0)
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
			tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
		var place: Transform3D = piece[1] if piece[1] is Transform3D else Transform3D(Basis.IDENTITY, piece[1] as Vector3)
		tools[material].append_from(mesh, 0, place)
	var made := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(made)
		made.surface_set_material(made.get_surface_count() - 1, material)
	return made


static func turned(at: Vector3, degrees: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(degrees * PI / 180.0), at)


## A flat round or square picture lying down, for a shader. Its UV runs left to right and away to near.
static func flat(size: Vector2, look: Material, parent: Node3D, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	node.mesh = quad
	node.material_override = look
	node.position = at
	node.rotation.x = -PI / 2.0
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node


## A strip of paper along a path, `across` wide. UV.x runs from 0 to 1 along it.
static func ribbon(path: PackedVector3Array, across: Vector3, material: Material) -> ArrayMesh:
	var total := 0.0
	for i: int in range(1, path.size()):
		total += path[i].distance_to(path[i - 1])
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var spots := PackedVector2Array()
	var indices := PackedInt32Array()
	var along := 0.0
	for i: int in path.size():
		if i > 0:
			along += path[i].distance_to(path[i - 1])
		var way := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var normal := way.cross(across.normalized()).normalized()
		for side: int in 2:
			points.append(path[i] + across * (side - 0.5))
			normals.append(normal)
			spots.append(Vector2(along / total, side))
		if i > 0:
			var a := i * 2 - 2
			indices.append_array(PackedInt32Array([a, a + 1, a + 2, a + 1, a + 3, a + 2]))
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_NORMAL] = normals
	surface[Mesh.ARRAY_TEX_UV] = spots
	surface[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	mesh.surface_set_material(0, material)
	return mesh


## Leaves out words and small parts from across the room.
static func hide_far(prop: Node3D) -> void:
	for node: Node in prop.find_children("*", "GeometryInstance3D", true, false):
		var thing := node as GeometryInstance3D
		if thing is Label3D or thing.get_aabb().get_longest_axis_size() < 0.13:
			thing.visibility_range_end = 5.0
