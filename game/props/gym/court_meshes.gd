class_name GymCourtMeshes
## The basketball court's moving parts, each drawn as one mesh.

const WHITE_IRON := "#e9e7df r0.45 m0.2"
const ORANGE := "#e4572e r0.42"
const IRON := "#c9421e r0.42 m0.3"
const NET_ROWS := 6
const NET_CORDS := 12
const NET_RADII: Array[float] = [0.232, 0.205, 0.178, 0.155, 0.14, 0.131, 0.134]

static var _kept: Dictionary[String, Mesh] = {}


## Joins meshes placed as [mesh, transform or place], one surface for each material.
static func merge(parts: Array) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for part: Array in parts:
		var mesh := part[0] as Mesh
		var at := part[1] as Transform3D if part[1] is Transform3D else Transform3D(Basis.IDENTITY, part[1])
		var material := mesh.surface_get_material(0)
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
			tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[material].set_material(material)
		var arrays := mesh.surface_get_arrays(0)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			arrays[extra] = null
		if arrays[Mesh.ARRAY_INDEX] == null:
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		tools[material].append_from(Shapes.loose(plain), 0, at)
	var made := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(made)
	return made


static func circle(radius: float, y: float, sides: int) -> PackedVector3Array:
	var path := PackedVector3Array()
	for i: int in sides + 1:
		path.append(Vector3(sin(TAU * i / sides) * radius, y, cos(TAU * i / sides) * radius))
	return path


static func hoop_board() -> Mesh:
	if not _kept.has("board"):
		var half := GymHoop.BOARD_HALF
		var low := GymHoop.BOARD_LOW
		var high := GymHoop.BOARD_HIGH
		var face := GymHoop.BOARD_FACE
		var middle := (low + high) / 2.0
		var parts := []
		for side: float in [-1.0, 1.0]:
			parts.append([Blocks.box_mesh(Vector3(0.035, high - low + 0.035, 0.04), WHITE_IRON), Vector3(side * half, middle, face - 0.02)])
			parts.append([Blocks.box_mesh(Vector3(0.05, 0.4, 0.002), "#f4f2ea r0.5"), Vector3(side * 0.28, 0.2, face - 0.0005)])
			# The steel behind the glass that the arms hold.
			parts.append([Blocks.box_mesh(Vector3(0.05, 0.78, 0.05), WHITE_IRON), Vector3(side * 0.62, 0.36, face - 0.05)])
		for y: float in [low, high]:
			parts.append([Blocks.box_mesh(Vector3(half * 2.0 + 0.035, 0.035, 0.04), WHITE_IRON), Vector3(0, y, face - 0.02)])
		for y: float in [0.0, 0.4]:
			parts.append([Blocks.box_mesh(Vector3(0.61, 0.05, 0.002), "#f4f2ea r0.5"), Vector3(0, y + 0.0, face - 0.0005)])
			parts.append([Blocks.box_mesh(Vector3(1.24, 0.05, 0.045), WHITE_IRON), Vector3(0, y + 0.02, face - 0.055)])
		# Pads along the bottom edge.
		parts.append([Blocks.rounded_mesh(Vector3(half * 2.0 + 0.06, 0.055, 0.075), 0.02, ORANGE), Vector3(0, low - 0.013, face - 0.02)])
		_kept["board"] = merge(parts)
	return _kept["board"]


static func hoop_rim() -> Mesh:
	if not _kept.has("rim"):
		var iron := Blocks.material(IRON)
		var face := GymHoop.BOARD_FACE
		var parts := [
			[Shapes.tube(circle(GymHoop.RING, 0.0, 40), GymHoop.BAR, iron, 8), Vector3.ZERO],
			[Blocks.box_mesh(Vector3(0.1, 0.012, -face - GymHoop.RING + 0.02), IRON), Vector3(0, -0.006, (face - GymHoop.RING) / 2.0)],
			[Blocks.box_mesh(Vector3(0.15, 0.13, 0.012), IRON), Vector3(0, -0.055, face + 0.006)],
		]
		for side: float in [-1.0, 1.0]:
			parts.append([Shapes.tube(PackedVector3Array([Vector3(side * 0.05, -0.1, face + 0.01), Vector3(side * 0.13, -0.012, -0.19)]), 0.008, iron, 6), Vector3.ZERO])
		for i: int in NET_CORDS: # Hooks for the net.
			var angle := TAU * i / NET_CORDS
			parts.append([Shapes.tube(PackedVector3Array([Vector3(0, 0, 0.004), Vector3(0, -0.018, 0.0), Vector3(0, -0.02, -0.008)]), 0.0025, iron, 4),
					Transform3D(Basis(Vector3.UP, angle), Vector3(sin(angle), 0, cos(angle)) * (GymHoop.RING - 0.002) + Vector3.DOWN * 0.008)])
		_kept["rim"] = merge(parts)
	return _kept["rim"]


## Twelve cords knotted into diamonds. court_net.gdshader moves them.
static func net() -> Mesh:
	if not _kept.has("net"):
		var parts := []
		var cord := Blocks.material("#f3f1ea r0.9")
		for row: int in NET_ROWS:
			for i: int in NET_CORDS:
				var from := _knot(row, i)
				for lean: int in [0, 1]:
					var to := _knot(row + 1, i - (0 if row % 2 == 1 else 1) + lean) if row > 0 or lean == 0 else _knot(row + 1, i)
					var middle := (from + to) / 2.0 + Vector3(from.x + to.x, 0, from.z + to.z).normalized() * 0.002
					parts.append([Shapes.tube(PackedVector3Array([from, middle, to]), 0.0034, cord, 4), Vector3.ZERO])
		_kept["net"] = merge(parts)
	return _kept["net"]


static func _knot(row: int, i: int) -> Vector3:
	var angle := TAU * (i + (0.5 if row % 2 == 1 else 0.0)) / NET_CORDS
	return Vector3(sin(angle) * NET_RADII[row], -0.02 - row * (GymHoop.NET - 0.02) / NET_ROWS, cos(angle) * NET_RADII[row])


static func arm(long: float) -> Mesh:
	if not _kept.has("arm"):
		_kept["arm"] = Shapes.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0, long)]), 0.021, Blocks.material(WHITE_IRON), 10)
	return _kept["arm"]
