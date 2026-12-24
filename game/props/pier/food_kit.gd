class_name PierFood
## What the stands of Cloud Pier share: popcorn, steam, and food that goes a bite at a time.

const STEEL := "#9b9c96 r0.4 m0.65"
const CREAM := "#cfc0a0 r0.8"
const CORAL := "#a8503f r0.75"
const PAPER := "#d9cfb8 r0.9"


## Makes something in the hand edible. `show` gets how many bites are left, and
## `end` gets the player after the last one. Without it, or with "gone" in its data,
## nothing remains.
static func edible(held: Held, verb: String, bites: int, noise: String, show: Callable, end := Callable()) -> void:
	held.verb = verb
	held.data["left"] = bites
	held.on_use = func(player: Player) -> void:
		held.data["left"] = int(held.data["left"]) - 1
		Sounds.play(player.camera, noise, Vector3(0, -0.12, -0.3), -8.0, randf_range(0.92, 1.1))
		if int(held.data["left"]) > 0:
			show.call(int(held.data["left"]))
			return
		if end.is_valid():
			end.call(player)
		if not end.is_valid() or held.data.has("gone"):
			Hands.of(player).discard()
			return
		held.verb = ""
		held.on_use = Callable()
		Hands.of(player).describe()


## One piece of popped corn, about a centimeter across.
static func kernel() -> Mesh:
	var made := BowlingAssembly.new()
	for lobe: Array in [[Vector3(0, 0, 0), 0.0105], [Vector3(0.0055, 0.003, 0.001), 0.009], [Vector3(-0.004, 0.004, 0.0045), 0.0088], [Vector3(-0.001, 0.002, -0.0055), 0.0086]]:
		made.ball(Vector3.ONE * float(lobe[1]), lobe[0] as Vector3, "#ffffff r0.85", Vector3.ZERO, 5)
	return made.build()


## Many copies of a mesh, drawn at once. Each one's color can differ.
static func many(mesh: Mesh, count: int, parent: Node3D) -> MultiMeshInstance3D:
	var made := MultiMeshInstance3D.new()
	made.multimesh = MultiMesh.new()
	made.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	made.multimesh.use_colors = true
	made.multimesh.mesh = mesh
	made.multimesh.instance_count = count
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(made)
	return made


## A color for a piece of popcorn, more golden with butter.
static func corn(i: int, butter := 0.0) -> Color:
	return Color("f3e7c4").lerp(Color("e8c873"), clampf(0.25 * fposmod(i * 0.618, 1.0) + butter, 0.0, 1.0))


## A thin column of steam that costs nothing to run.
static func steam(parent: Node3D, at: Vector3, width: float, height: float, strength := 0.16) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/props/pier/food_steam.gdshader")
	paint.set_shader_parameter(&"strength", strength)
	var quad := QuadMesh.new()
	quad.size = Vector2(width, height)
	quad.material = paint
	var made := MeshInstance3D.new()
	made.mesh = quad
	made.position = at + Vector3.UP * height / 2.0
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.visibility_range_end = 12.0
	parent.add_child(made)


## Runs a prop's `_process` only while the player is within `reach` meters.
static func only_near(prop: Prop, reach: float) -> void:
	var timer := Timer.new()
	timer.wait_time = 0.4
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		var camera := prop.get_viewport().get_camera_3d()
		prop.set_process(camera != null and camera.global_position.distance_to(prop.global_position) < reach))
	prop.add_child(timer)


## Stops drawing the small parts a prop made from afar. Its still parts are in the stands.
static func small(prop: Prop, reach := 7.0) -> void:
	for node: Node in prop.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).visibility_range_end = reach


## A grid for shaders that shape it themselves from UV: around and up.
static func grid(around: int, up: int, room: AABB) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j: int in up + 1:
		for i: int in around + 1:
			var angle := TAU * i / around
			tool.set_uv(Vector2(float(i) / around, float(j) / up))
			tool.set_normal(Vector3(sin(angle), 0, cos(angle)))
			tool.add_vertex(Vector3(sin(angle), float(j) / up, cos(angle)) * 0.1)
	for j: int in up:
		for i: int in around:
			var a := j * (around + 1) + i
			for corner: int in [a, a + around + 1, a + 1, a + 1, a + around + 1, a + around + 2]:
				tool.add_index(corner)
	var made := tool.commit()
	made.custom_aabb = room
	return made


## Copies of a grid that a shader spreads out into layers, by INSTANCE_CUSTOM.x from 0 to 1.
static func layers(mesh: Mesh, count: int, paint: ShaderMaterial, room: AABB, parent: Node3D) -> MultiMeshInstance3D:
	var made := MultiMeshInstance3D.new()
	made.multimesh = MultiMesh.new()
	made.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	made.multimesh.use_custom_data = true
	made.multimesh.mesh = mesh
	made.multimesh.instance_count = count
	for i: int in count:
		made.multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		made.multimesh.set_instance_custom_data(i, Color(float(i) / maxf(count - 1, 1), 0, 0, 0))
	made.multimesh.custom_aabb = room
	made.material_override = paint
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(made)
	return made


## Rounded food along X from `from` to `to` meters, cut flat wherever it stops short of its
## own ends at half of `length`. `outline` is its cross-section in z and y.
static func loaf(outline: PackedVector2Array, length: float, from: float, to: float, tip: float, skin: String, crumb: String, into: BowlingAssembly) -> void:
	var half := length / 2.0
	var rings: Array[PackedVector3Array] = []
	var middle := Vector2.ZERO
	for point: Vector2 in outline:
		middle += point / outline.size()
	var steps := 14
	for i: int in steps + 1:
		var x := lerpf(from, to, (1.0 - cos(PI * i / steps)) / 2.0)
		var edge := clampf((half - absf(x)) / tip, 0.0, 1.0)
		var size := sqrt(maxf(1.0 - (1.0 - edge) * (1.0 - edge), 0.0))
		var ring := PackedVector3Array()
		for point: Vector2 in outline:
			var at := middle + (point - middle) * size
			ring.append(Vector3(x, at.y, at.x))
		rings.append(ring)
	var side := SurfaceTool.new()
	side.begin(Mesh.PRIMITIVE_TRIANGLES)
	side.set_smooth_group(0)
	var turn := 1.0 if not Geometry2D.is_polygon_clockwise(outline) else -1.0
	for i: int in steps:
		for j: int in outline.size():
			var next := (j + 1) % outline.size()
			var corners: Array[Vector3] = [rings[i][j], rings[i + 1][j], rings[i + 1][next], rings[i][j], rings[i + 1][next], rings[i][next]]
			if turn < 0.0:
				corners.reverse()
			for corner: Vector3 in corners:
				side.add_vertex(corner)
	side.index()
	side.generate_normals()
	into.add(side.commit(), Vector3.ZERO, skin)
	var cap := SurfaceTool.new()
	cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	var triangles := Geometry2D.triangulate_polygon(outline)
	var cut := false
	for end: int in 2:
		var x := from if end == 0 else to
		if absf(x) > half - tip * 0.6:
			continue
		cut = true
		var ring := rings[0 if end == 0 else steps]
		cap.set_normal(Vector3(-1 if end == 0 else 1, 0, 0))
		for i: int in range(0, triangles.size(), 3):
			var corners: Array[Vector3] = [ring[triangles[i]], ring[triangles[i + 1]], ring[triangles[i + 2]]]
			var way := (corners[1] - corners[0]).cross(corners[2] - corners[0]).x
			if (way > 0.0) == (end == 1): # Front faces wind clockwise.
				corners.reverse()
			for corner: Vector3 in corners:
				cap.add_vertex(corner)
	if cut:
		into.add(cap.commit(), Vector3.ZERO, crumb)
