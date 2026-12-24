class_name HotelParts
## Moving parts for the guest rooms. Every room shares the same meshes: each is
## put together once, with one surface for each material.
##
## The part functions measure like floor_kit.py: x and z of the middle, y of the
## underside.

## Bed linen and towels, whiter than the cloth on the tables.
const LINEN := "#e9e0cd r0.95"
const DOCUMENT_BACK := 0.6 # Seconds until a page that was put down is gone.

static var _meshes: Dictionary[String, ArrayMesh] = {}


## The mesh called `key`. `build` returns its parts the first time it is needed.
static func shared(key: String, build: Callable) -> ArrayMesh:
	if not _meshes.has(key):
		_meshes[key] = merge(build.call() as Array)
	return _meshes[key]


static func merge(parts: Array) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for made: Array in parts:
		var mesh := made[0] as Mesh
		var material := mesh.surface_get_material(0)
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
			tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[material].set_material(material)
		# Shapes differ in what they store, so keep only what all of them have.
		var arrays := mesh.surface_get_arrays(0)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			arrays[extra] = null
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		tools[material].append_from(plain, 0, made[1] as Transform3D)
	var merged := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(merged)
	return merged


static func box(w: float, h: float, d: float, x: float, y: float, z: float, material: String, radius := 0.0) -> Array:
	var mesh: Mesh = Blocks.rounded_mesh(Vector3(w, h, d), radius, material) if radius > 0.0 else Blocks.box_mesh(Vector3(w, h, d), material)
	return [mesh, Transform3D(Basis.IDENTITY, Vector3(x, y + h / 2.0, z))]


static func cylinder(across: float, h: float, x: float, y: float, z: float, material: String) -> Array:
	return [Blocks.cylinder_mesh(Vector3(across, h, across), material), Transform3D(Basis.IDENTITY, Vector3(x, y + h / 2.0, z))]


static func lathe(outline: Array[Vector2], x: float, y: float, z: float, material: String, stretch := Vector2.ONE) -> Array:
	return [Shapes.lathe(PackedVector2Array(outline), Blocks.material(material), 32, stretch), Transform3D(Basis.IDENTITY, Vector3(x, y, z))]


static func tube(path: Array[Vector3], radius: float, material: String) -> Array:
	return [Shapes.tube(PackedVector3Array(path), radius, Blocks.material(material), 8), Transform3D.IDENTITY]


## Turns a part around its own middle, in degrees.
static func turned(made: Array, degrees: Vector3) -> Array:
	var at := made[1] as Transform3D
	return [made[0], Transform3D(Basis.from_euler(degrees * PI / 180.0) * at.basis, at.origin)]


## Hanging cloth in soft folds, seen from both sides. It hangs from y = 0 and
## runs from x = 0 to `width`, so scaling x gathers it.
static func cloth(width: float, height: float, folds: int, depth: float, material: String) -> Array:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material(material))
	var steps := folds * 6
	var points: Array[Vector3] = []
	var normals: Array[Vector3] = []
	for i: int in steps + 1:
		var part := float(i) / steps
		var turn := part * folds * TAU
		points.append(Vector3(part * width, 0, sin(turn) * depth))
		normals.append(Vector3(-cos(turn) * depth * folds * TAU / width, 0, 1).normalized())
	for i: int in steps:
		for side: float in [1.0, -1.0]:
			var order: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]
			if side < 0.0:
				order.reverse()
			for corner: Vector2i in order:
				tool.set_normal(normals[i + corner.x] * side)
				tool.add_vertex(points[i + corner.x] + Vector3(0, -height * corner.y, side * 0.002))
	return [tool.commit(), Transform3D.IDENTITY]


## A sheet thrown over something `size` big, down to the ground.
static func sheet(size: Vector3, material: String) -> Array:
	const AROUND := 56
	var rings: Array[Array] = []
	# How far down, how far out, and how deep the folds are.
	for level: Vector3 in [Vector3(0, -0.5, 0), Vector3(0, -0.06, 0), Vector3(0.015, -0.015, 0), Vector3(0.06, 0.005, 0.004),
			Vector3(0.45, 0.02, 0.014), Vector3(0.8, 0.04, 0.026), Vector3(1, 0.06, 0.036)]:
		var ring: Array[Vector3] = []
		for i: int in AROUND:
			var angle := TAU * i / AROUND
			var way := Vector2(cos(angle), sin(angle))
			# A rounded rectangle.
			var reach := 1.0 / pow(pow(absf(way.x), 8.0) + pow(absf(way.y), 8.0), 0.125)
			var half := Vector2(size.x, size.z) / 2.0
			var fold := (sin(angle * 11.0 + 0.7) + 0.6 * sin(angle * 17.0 + 2.0)) * level.z
			var out := half * (0.0 if level.y <= -0.5 else 1.0) + Vector2.ONE * (maxf(level.y, -0.06) + fold if level.y > -0.5 else 0.0)
			var down := level.x if level.x < 0.1 and level.x > 0.0 else level.x * size.y
			var dip := 0.008 * sin(angle * 3.0) if level.y == -0.06 else 0.0
			ring.append(Vector3(way.x * reach * out.x, size.y - down + dip + 0.004, way.y * reach * out.y))
		rings.append(ring)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material(material))
	tool.set_smooth_group(0)
	for r: int in rings.size() - 1:
		for i: int in AROUND:
			var next := (i + 1) % AROUND
			for point: Vector3 in [rings[r][i], rings[r + 1][next], rings[r][next], rings[r][i], rings[r + 1][i], rings[r + 1][next]] as Array[Vector3]:
				tool.add_vertex(point)
	tool.generate_normals()
	return [tool.commit(), Transform3D.IDENTITY]


## Lets the player point at a handle, or straight through it.
static func allow(handle: Interactable, now: bool) -> void:
	handle.enabled = now
	handle.collision_layer = Interactable.LAYER if now else 0


## Holds up a page from data/documents that is only made while it is read. A
## page ready to read costs memory, and thirteen rooms have several each.
static func read(parent: Node3D, player: Player, text: String, at: Vector3) -> Document:
	var page := Document.new()
	page.text = text
	page.position = at
	parent.add_child(page)
	page.finished.connect(func() -> void:
		if page.is_inside_tree():
			page.get_tree().create_timer(DOCUMENT_BACK, false).timeout.connect(page.queue_free))
	page.use(player)
	return page


## The things in the same room as `node` that can change while a guest sleeps.
static func neighbors(node: Node3D, group: StringName) -> Array[Node3D]:
	var found: Array[Node3D] = []
	var hotel := Hotel.of(node)
	var here := hotel.place_of(node.global_position) if hotel != null else ""
	for other: Node in node.get_tree().get_nodes_in_group(group):
		var there := (other as Node3D).global_position
		if other != node and there.distance_to(node.global_position) < 11.0 and (hotel == null or hotel.place_of(there) == here):
			found.append(other as Node3D)
	return found
