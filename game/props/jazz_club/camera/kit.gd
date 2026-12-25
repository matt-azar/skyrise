class_name LullCameraKit
## Small helpers for the camera girl's things: joining still parts, and making
## the press camera's body, which is seen in the hand and on the shelf.

const BLACK := "#121113 r0.62"
const NICKEL := "#c9c8c4 r0.25 m1"
const STEEL := "#8f8f8c r0.35 m0.9"
const OAK := "#8a5a34 r0.5"
const CHERRY := "#5e2f1e r0.38"


## Joins the plain meshes directly under a node into one, a surface for each material.
static func merge(home: Node3D, keep: Array = []) -> MeshInstance3D:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for node: Node in home.get_children():
		var piece := node as MeshInstance3D
		if piece == null or piece in keep or piece.get_child_count() > 0 or piece.mesh == null or piece.mesh is TextMesh:
			continue
		var look := piece.mesh.surface_get_material(0)
		if look is ShaderMaterial:
			continue
		if not tools.has(look):
			tools[look] = SurfaceTool.new()
			tools[look].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[look].set_material(look)
		var from := Shapes.arrays_of(piece.mesh)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = from[Mesh.ARRAY_VERTEX]
		arrays[Mesh.ARRAY_NORMAL] = from[Mesh.ARRAY_NORMAL]
		arrays[Mesh.ARRAY_INDEX] = from[Mesh.ARRAY_INDEX] if from[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range((from[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		Shapes.know(plain, arrays)
		tools[look].append_from(Shapes.loose(plain), 0, piece.transform)
		home.remove_child(piece)
		piece.queue_free()
	if tools.is_empty():
		return null
	var whole := ArrayMesh.new()
	for look: Material in tools:
		tools[look].commit(whole)
	var node := MeshInstance3D.new()
	node.name = "Joined"
	node.mesh = whole
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	home.add_child(node)
	return node


static func add(home: Node3D, mesh: Mesh, at: Vector3, turn := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.rotation = turn
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	home.add_child(node)
	return node


static func block(home: Node3D, size: Vector3, at: Vector3, look: String, radius := 0.003) -> MeshInstance3D:
	return add(home, Blocks.rounded_mesh(size, radius, look), at)


static func rod(home: Node3D, path: Array[Vector3], radius: float, look: String, sides := 6) -> MeshInstance3D:
	return add(home, Shapes.tube(PackedVector3Array(path), radius, Blocks.material(look), sides), Vector3.ZERO)


## A turned part whose axis points along -Z, starting at `at`.
static func turned(home: Node3D, outline: Array[Vector2], at: Vector3, look: String, sides := 20) -> MeshInstance3D:
	return add(home, Shapes.lathe(PackedVector2Array(outline), Blocks.material(look), sides), at, Vector3(-PI / 2.0, 0, 0))


static func words(home: Node3D, text: String, tall: float, at: Vector3, color: Color, font: String, turn := Vector3.ZERO) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = Lettering.font(font)
	label.font_size = 48
	label.pixel_size = tall / 48.0
	label.outline_size = 0
	label.modulate = color
	label.position = at
	label.rotation = turn
	label.shaded = true
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	home.add_child(label)
	return label


## The bellows between two frames: a square tube in pleats, smaller toward the lens (-Z).
static func bellows(home: Node3D, back: float, front: float, size: Vector2, narrow: Vector2, up: float, pleats: int, look: String) -> void:
	for i: int in pleats * 2:
		var t := (i + 0.5) / (pleats * 2.0)
		var wide := size.lerp(narrow, t) * (1.0 if i % 2 == 0 else 0.86)
		add(home, Blocks.box_mesh(Vector3(wide.x, wide.y, absf(front - back) / (pleats * 2.0) * (0.55 if i % 2 == 0 else 1.6)), look), Vector3(0, up, lerpf(back, front, t)))


## Birdie's press camera, made by Halloran. The lens looks along -Z and the origin is under its middle.
## Returns the bulb, which hides once it is used.
static func press_camera(home: Node3D) -> Node3D:
	var body := Node3D.new()
	home.add_child(body)
	# The box, its edges, and the drop bed with its rails.
	block(body, Vector3(0.186, 0.19, 0.078), Vector3(0, 0.107, 0.02), BLACK, 0.007)
	for x: float in [-1.0, 1.0]:
		for y: float in [0.0135, 0.2005]:
			rod(body, [Vector3(x * 0.0925, y, -0.018), Vector3(x * 0.0925, y, 0.058)], 0.0018, NICKEL)
	for z: float in [-0.019, 0.059]:
		rod(body, [Vector3(-0.0925, 0.012, z), Vector3(0.0925, 0.012, z), Vector3(0.0925, 0.202, z), Vector3(-0.0925, 0.202, z), Vector3(-0.0925, 0.012, z)], 0.0016, NICKEL)
	block(body, Vector3(0.15, 0.01, 0.135), Vector3(0, 0.017, -0.087), BLACK, 0.004)
	block(body, Vector3(0.144, 0.003, 0.128), Vector3(0, 0.0235, -0.086), CHERRY, 0.001)
	for x: float in [-1.0, 1.0]:
		block(body, Vector3(0.008, 0.006, 0.126), Vector3(x * 0.045, 0.027, -0.086), NICKEL, 0.0015)
		rod(body, [Vector3(x * 0.074, 0.02, -0.12), Vector3(x * 0.088, 0.1, -0.02)], 0.0024, NICKEL) # The struts.
		var knob := turned(body, [Vector2(0, 0), Vector2(0.011, 0), Vector2(0.011, 0.008), Vector2(0.008, 0.01), Vector2(0, 0.01)], Vector3(x * 0.076, 0.02, -0.142), NICKEL, 14)
		knob.rotation = Vector3(0, 0, -x * PI / 2.0)
	bellows(body, -0.02, -0.112, Vector2(0.142, 0.15), Vector2(0.086, 0.088), 0.108, 11, "#1f1d20 r0.75")
	# The lens standard, the shutter and the glass.
	block(body, Vector3(0.112, 0.112, 0.01), Vector3(0, 0.108, -0.118), NICKEL, 0.004)
	block(body, Vector3(0.092, 0.092, 0.006), Vector3(0, 0.108, -0.125), BLACK, 0.002)
	for x: float in [-1.0, 1.0]:
		rod(body, [Vector3(x * 0.054, 0.03, -0.118), Vector3(x * 0.054, 0.176, -0.118)], 0.0035, NICKEL)
	block(body, Vector3(0.05, 0.02, 0.016), Vector3(0, 0.036, -0.118), NICKEL, 0.003)
	turned(body, [Vector2(0, 0), Vector2(0.034, 0), Vector2(0.034, 0.012), Vector2(0.031, 0.014), Vector2(0.031, 0.017), Vector2(0.024, 0.018), Vector2(0.024, 0.026), Vector2(0.021, 0.027), Vector2(0.0185, 0.02)], Vector3(0, 0.108, -0.127), BLACK, 28)
	turned(body, [Vector2(0.0315, 0), Vector2(0.0345, 0), Vector2(0.0345, 0.0035), Vector2(0.0315, 0.0035)], Vector3(0, 0.108, -0.1385), NICKEL, 28)
	turned(body, [Vector2(0, 0), Vector2(0.018, 0), Vector2(0.011, 0.004), Vector2(0, 0.0052)], Vector3(0, 0.108, -0.1465), "#1c2540 r0.04 m0.7", 20)
	for i: int in 12:
		var a := TAU * i / 12.0
		block(body, Vector3(0.0012, 0.004, 0.0012), Vector3(sin(a) * 0.0275, 0.108 + cos(a) * 0.0275, -0.1445), "#e6dabd r0.6", 0.0004).rotation.z = -a
	rod(body, [Vector3(0.03, 0.128, -0.134), Vector3(0.04, 0.142, -0.134)], 0.0022, NICKEL)
	rod(body, [Vector3(-0.03, 0.09, -0.134), Vector3(-0.05, 0.082, -0.134), Vector3(-0.072, 0.09, -0.118), Vector3(-0.09, 0.115, -0.07), Vector3(-0.104, 0.12, -0.03)], 0.0022, "#2a2a2e r0.8") # The cable release.
	# The wire finder in front and its peep sight behind.
	rod(body, [Vector3(-0.058, 0.172, -0.118), Vector3(-0.058, 0.258, -0.118), Vector3(0.058, 0.258, -0.118), Vector3(0.058, 0.172, -0.118), Vector3(-0.058, 0.172, -0.118)], 0.0013, NICKEL)
	rod(body, [Vector3(-0.058, 0.215, -0.118), Vector3(0.058, 0.215, -0.118)], 0.0006, NICKEL, 4)
	rod(body, [Vector3(0, 0.172, -0.118), Vector3(0, 0.258, -0.118)], 0.0006, NICKEL, 4)
	rod(body, [Vector3(0.012, 0.2, 0.045), Vector3(0.012, 0.236, 0.045)], 0.0018, NICKEL)
	block(body, Vector3(0.014, 0.014, 0.002), Vector3(0.012, 0.24, 0.045), NICKEL, 0.0008)
	# The tube finder on top, the rangefinder on the right and the strap.
	turned(body, [Vector2(0, 0), Vector2(0.011, 0), Vector2(0.011, 0.058), Vector2(0.015, 0.06), Vector2(0.015, 0.074), Vector2(0.012, 0.074), Vector2(0, 0.07)], Vector3(-0.03, 0.217, 0.052), BLACK, 18)
	turned(body, [Vector2(0.0145, 0), Vector2(0.0158, 0), Vector2(0.0158, 0.004), Vector2(0.0145, 0.004)], Vector3(-0.03, 0.217, -0.018), NICKEL, 18)
	block(body, Vector3(0.018, 0.012, 0.05), Vector3(-0.03, 0.206, 0.02), NICKEL, 0.002)
	block(body, Vector3(0.026, 0.104, 0.036), Vector3(0.106, 0.128, 0.018), BLACK, 0.006)
	for y: float in [0.098, 0.158]:
		turned(body, [Vector2(0, 0), Vector2(0.008, 0), Vector2(0.008, 0.003), Vector2(0.0055, 0.003), Vector2(0, 0.001)], Vector3(0.107, y, 0.001), NICKEL, 14)
	rod(body, [Vector3(0.096, 0.052, 0.02), Vector3(0.128, 0.062, 0.024), Vector3(0.137, 0.11, 0.028), Vector3(0.128, 0.176, 0.024), Vector3(0.096, 0.186, 0.02)], 0.0065, "#4a2a1c r0.6", 8)
	# The back: a hood over the ground glass, and a holder with its dark slide.
	block(body, Vector3(0.166, 0.15, 0.014), Vector3(0, 0.108, 0.066), "#1b1a1d r0.45", 0.003)
	block(body, Vector3(0.142, 0.118, 0.012), Vector3(0, 0.106, 0.079), BLACK, 0.004)
	block(body, Vector3(0.05, 0.004, 0.006), Vector3(0, 0.168, 0.083), NICKEL, 0.0015)
	block(body, Vector3(0.018, 0.148, 0.006), Vector3(-0.092, 0.108, 0.069), "#2f2c30 r0.4", 0.001) # The slide's tab.
	for i: int in 3:
		block(body, Vector3(0.008, 0.012, 0.0068), Vector3(-0.092, 0.07 + i * 0.038, 0.0695), "#e9e6dc r0.5", 0.001)
	# The flash: a battery case, a bracket and a bowl.
	for y: float in [0.06, 0.15]:
		block(body, Vector3(0.03, 0.009, 0.014), Vector3(-0.106, y, 0.0), NICKEL, 0.002)
	add(body, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.0165, 0), Vector2(0.0185, 0.004), Vector2(0.0185, 0.012), Vector2(0.0172, 0.014), Vector2(0.0172, 0.2), Vector2(0.0188, 0.202), Vector2(0.0188, 0.226), Vector2(0.015, 0.232), Vector2(0, 0.233)]), Blocks.material(NICKEL), 22), Vector3(-0.13, 0.012, 0.0))
	for i: int in 6:
		add(body, Shapes.lathe(PackedVector2Array([Vector2(0.0174, 0), Vector2(0.0182, 0.0008), Vector2(0.0182, 0.0024), Vector2(0.0174, 0.0032)]), Blocks.material(STEEL), 22), Vector3(-0.13, 0.05 + i * 0.012, 0.0))
	block(body, Vector3(0.012, 0.012, 0.008), Vector3(-0.13, 0.19, 0.0185), "#8a2a20 r0.4", 0.004)
	rod(body, [Vector3(-0.13, 0.245, 0.0), Vector3(-0.13, 0.275, -0.004), Vector3(-0.13, 0.285, -0.014)], 0.008, NICKEL, 10)
	turned(body, [Vector2(0.012, 0.003), Vector2(0.02, 0.004), Vector2(0.045, 0.015), Vector2(0.064, 0.036), Vector2(0.0705, 0.052), Vector2(0.073, 0.052), Vector2(0.073, 0.05), Vector2(0.066, 0.034), Vector2(0.046, 0.0125), Vector2(0.02, 0.0), Vector2(0.0, -0.002)], Vector3(-0.13, 0.285, -0.012), "#e4e3df r0.16 m1", 32)
	turned(body, [Vector2(0, -0.002), Vector2(0.02, 0.0), Vector2(0.046, 0.0125), Vector2(0.066, 0.034), Vector2(0.073, 0.05), Vector2(0.073, 0.052)], Vector3(-0.13, 0.285, -0.012), NICKEL, 32)
	words(body, "HALLORAN", 0.013, Vector3(0, 0.196, -0.0205), Color("#d8b072"), "deco", Vector3(0, PI, 0))
	words(body, "Pressman 45", 0.009, Vector3(0.03, 0.03, -0.1555), Color("#d8b072"), "script", Vector3(0, PI, 0))
	words(body, "B. KANE  THE LULL", 0.0085, Vector3(0, 0.183, 0.0595), Color("#e6dabd"), "typed")
	merge(body)
	var bulb := Node3D.new()
	bulb.position = Vector3(-0.13, 0.285, -0.034)
	body.add_child(bulb)
	add(bulb, Shapes.sphere(Vector3(0.034, 0.034, 0.044), Blocks.material("#f2f6fb r0.08 a0.55"), 18), Vector3.ZERO)
	add(bulb, Shapes.sphere(Vector3(0.022, 0.022, 0.03), Blocks.material("#cfd6de r0.3 m0.7"), 9), Vector3.ZERO)
	turned(bulb, [Vector2(0, 0), Vector2(0.008, 0), Vector2(0.008, 0.012), Vector2(0, 0.012)], Vector3(0, 0, 0.03), "#b8924e r0.32 m0.9", 12)
	return bulb
