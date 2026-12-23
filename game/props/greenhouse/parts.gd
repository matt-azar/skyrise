class_name GreenhouseParts
## Paints and small helpers shared by the greenhouse's pipes, lamps and switches.

const IRON := "#3f6b5c r0.45 m0.35"
const DARK_IRON := "#22382f r0.5 m0.4"
const COPPER := "#b0693c r0.35 m0.9"
const BRASS := "#b8924a r0.3 m0.9"
const CREAM := "#ece6d2 r0.35"
const LABEL := "#1f3d30 r0.5"
const STONE := "#b9b3a2 r0.8"
const DARK_WOOD := "#4a3120 r0.6"
const LETTERS := Color("ece6d2")
## Dark green for lettering on enamel.
const INK := Color("1f3d30")
const MOON := Color("9fc4ff")
const WARM := Color("ffd9a0")

static var _joined: Dictionary[String, ArrayMesh] = {}
static var _puff: GradientTexture2D


## Draws all the meshes under a node as one, with a surface for each material.
## Give parts that always look the same a `key`, so copies share them.
static func join(root: Node3D, key := "") -> MeshInstance3D:
	var mesh: ArrayMesh = _joined.get(key)
	var parts := root.find_children("*", "MeshInstance3D", true, false)
	if mesh == null:
		mesh = ArrayMesh.new()
		var tools: Dictionary[Material, SurfaceTool] = {}
		for node: Node in parts:
			var part := node as MeshInstance3D
			var paint := part.mesh.surface_get_material(0)
			if not tools.has(paint):
				tools[paint] = SurfaceTool.new()
				tools[paint].begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[paint].set_material(paint)
			var arrays := part.mesh.surface_get_arrays(0)
			for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
				arrays[extra] = null
			var plain := ArrayMesh.new()
			plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var place := part.transform
			var parent := part.get_parent()
			while parent != root:
				place = (parent as Node3D).transform * place
				parent = parent.get_parent()
			tools[paint].append_from(plain, 0, place)
		for paint: Material in tools:
			tools[paint].commit(mesh)
		if not key.is_empty():
			_joined[key] = mesh
	for node: Node in parts:
		node.get_parent().remove_child(node)
		node.queue_free()
	return Blocks.add_mesh(root, "Joined", mesh, Vector3.ZERO)


## A circle for a tube to follow, around z.
static func circle(radius: float, steps := 28, at := Vector3.ZERO) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i: int in steps + 1:
		path.append(at + Vector3(cos(TAU * i / steps), sin(TAU * i / steps), 0) * radius)
	return path


## A brass handwheel that faces +Z, on its own node so it can turn.
static func wheel(prop: Prop, radius: float, at: Vector3) -> Node3D:
	var hub := prop.pivot(at)
	prop.tube(circle(radius), radius * 0.085, BRASS, hub)
	for i: int in 5:
		var way := Vector3(cos(TAU * i / 5.0), sin(TAU * i / 5.0), 0)
		prop.tube([way * radius * 0.15, way * radius * 0.5 + Vector3(-way.y, way.x, 0) * radius * 0.07, way * radius], radius * 0.055, BRASS, hub)
	var boss := prop.lathe([Vector2(0, -0.022), Vector2(radius * 0.24, -0.022), Vector2(radius * 0.24, 0.006),
			Vector2(radius * 0.13, 0.016), Vector2(radius * 0.13, 0.024), Vector2(0, 0.028)], Vector3.ZERO, BRASS, hub)
	boss.rotation.x = PI / 2.0
	join(hub, "wheel %.3f" % radius).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return hub


## An enamel plate with a line of lettering, facing +Z.
static func plate(prop: Prop, text: String, size: Vector2, at: Vector3, parent: Node3D = null) -> void:
	var home: Node3D = prop if parent == null else parent
	prop.rounded(Vector3(size.x + 0.012, size.y + 0.012, 0.006), 0.002, at, BRASS, home)
	prop.rounded(Vector3(size.x, size.y, 0.008), 0.003, at + Vector3(0, 0, 0.001), LABEL, home)
	prop.words(text, size.y * 0.72, at + Vector3(0, 0, 0.0062), LETTERS, "serif_bold", home)


## A soft round smudge for mist.
static func puff() -> GradientTexture2D:
	if _puff == null:
		_puff = GradientTexture2D.new()
		_puff.width = 64
		_puff.height = 64
		_puff.fill = GradientTexture2D.FILL_RADIAL
		_puff.fill_from = Vector2(0.5, 0.5)
		_puff.fill_to = Vector2(1.0, 0.5)
		_puff.gradient = Gradient.new()
		_puff.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		_puff.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.42), Color(1, 1, 1, 0)])
	return _puff
