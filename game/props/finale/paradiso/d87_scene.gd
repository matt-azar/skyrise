class_name D87Scene
extends Prop
## What the Moon is made of besides its land: everything that grows on the last piece of the
## garden, the stream, the faces in the shell, the cloud, the light above and the petals that
## go up to it. Where things grow is in data/finale/d87.json, from tools/finale/land/d87.py.

const PLACES := "res://data/finale/d87.json"
const FACES := preload("res://art/textures/finale_faces/d87.png")
const GRASS := preload("res://game/props/finale/paradiso/d87_grass.gdshader")
const FACE := preload("res://game/props/finale/paradiso/d87_face.gdshader")
const CLOUD := preload("res://game/props/finale/paradiso/d87_cloud.gdshader")
const DISK := preload("res://game/props/finale/paradiso/d87_disk.gdshader")
const SHAFT := preload("res://game/props/finale/paradiso/d87_shaft.gdshader")
const PETAL := preload("res://game/props/finale/paradiso/d87_petal.gdshader")
const STREAM := preload("res://game/props/finale/paradiso/d87_stream.gdshader")
const BEAD := preload("res://game/props/finale/paradiso/d87_bead.gdshader")
const WHITE := Color(1.0, 0.98, 0.93)
const GOLD := Color(0.95, 0.62, 0.13)
const GALLERY := 26.0 ## Its height, and how wide the hole in it is.
const HOLE := 11.0
const CLOUD_HEIGHT := 17.0
## The faces: which, how many degrees from south toward east, how high, how large, how clear, and how many degrees each leans.
const WALL: Array[Array] = [
	[0, 0.0, -13.4, 17.0, 0.9, 5.0], [1, 46.0, -10.6, 8.5, 0.6, -8.0], [2, -45.0, -12.6, 10.5, 0.6, 12.0],
	[1, 31.0, 7.4, 19.0, 0.85, 7.0], [5, -17.0, 9.6, 11.0, 0.68, -11.0], [3, 72.0, 5.4, 11.5, 0.68, -7.0], [4, -60.0, 6.6, 15.0, 0.74, 9.0],
	[2, 112.0, 8.0, 17.0, 0.74, -5.0], [0, -106.0, 5.6, 11.0, 0.68, 14.0], [4, 150.0, 9.0, 14.0, 0.68, -12.0], [3, -152.0, 7.0, 17.0, 0.68, 6.0],
]
const TIP := Vector3(1.3, 0.72, 12.95) ## The end of the tongue.

var speaker_face: ShaderMaterial ## Piccarda, before whom the player rests.

var _places: Dictionary = {}


static func axis(y: float) -> float:
	return 15.0 + 0.25 * y


## A point of the shell, as `pearl` in tools/finale/land/d87.py but smooth.
static func shell(angle: float, y: float) -> Vector3:
	var r := 22.5 * sqrt(maxf(1.0 - pow((y - 5.0) / 37.0, 2.0), 0.0)) - 0.12
	return Vector3(sin(angle) * r, y, axis(y) + cos(angle) * r)


## Runs on the thread that reads the floor.
func prepare() -> void:
	_places = Building.read_json(PLACES)


func _ready() -> void:
	add_to_group(&"d87_scene")
	if _places.is_empty():
		prepare()
	_grow()
	await FloorManager.breathe(self)
	_run_stream()
	_add_faces()
	await FloorManager.breathe(self)
	_add_sky()
	_add_petals()
	_add_beads()
	_add_lights()
	loop("loop_hotel_odd_stream", Vector3(3.4, 0.2, 7.0), -16.0, 14.0).play()


static func of(node: Node) -> D87Scene:
	return node.get_tree().get_first_node_in_group(&"d87_scene") as D87Scene


# What grows.

func _grow() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1
	var grass: Array = _places.grass
	var tufts: Array[Transform3D] = []
	for i: int in range(0, grass.size(), 4):
		tufts.append(Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3(1.0, 1.0, 1.0) * float(grass[i + 3])), _at(grass, i)))
	_many(_tuft(), tufts, _green(Color("#0a2016"), Color("#6f9a45"), 0.34)).visibility_range_end = 32.0 # From above, the turf alone is as green.
	var kinds: Array[Array] = [[], []]
	var flowers: Array = _places.flowers
	for i: int in range(0, flowers.size(), 5):
		var lean := Basis.from_euler(Vector3(dice.randf_range(-0.2, 0.2), dice.randf() * TAU, dice.randf_range(-0.2, 0.2)))
		kinds[int(flowers[i + 4])].append(Transform3D(lean.scaled(Vector3.ONE * float(flowers[i + 3]) * dice.randf_range(0.8, 1.2)), _at(flowers, i)))
	for kind: int in 2:
		var paint := _green(Color.WHITE, Color.WHITE, 0.3)
		paint.set_shader_parameter(&"petals", true)
		_many(_flower(kind), Array(kinds[kind], TYPE_TRANSFORM3D, &"", null) as Array[Transform3D], paint)
	for group: int in 2: # The vines, and the laurel.
		var leaves: Array = _places.leaves[group]
		var spots: Array[Transform3D] = []
		for i: int in range(0, leaves.size(), 10):
			var tip := _at(leaves, i + 3)
			var face := _at(leaves, i + 6)
			var side := tip.cross(face).normalized()
			spots.append(Transform3D(Basis(side, tip, side.cross(tip)).scaled(Vector3.ONE * float(leaves[i + 9])), _at(leaves, i)))
		var paint := _green(Color("#1d4020") if group == 0 else Color("#1a3a22"), Color("#86ab4c") if group == 0 else Color("#7c9a50"), 1.0)
		paint.set_shader_parameter(&"leaves", true)
		_many(_leaf(0.42 if group == 0 else 0.2), spots, paint)
	var blooms: Array = _places.blooms
	var open: Array[Transform3D] = []
	for i: int in range(0, blooms.size(), 7):
		var up := _at(blooms, i + 3)
		var side := up.cross(Vector3(0.31, 0.2, 0.92)).normalized()
		open.append(Transform3D(Basis(side, up, side.cross(up)).scaled(Vector3.ONE * float(blooms[i + 6])), _at(blooms, i)))
	var paint := _green(Color.WHITE, Color.WHITE, 0.3)
	paint.set_shader_parameter(&"petals", true)
	_many(_bloom(), open, paint)
	var stems := (load("res://art/models/finale_rock/d87_stems.glb") as PackedScene).instantiate()
	var wood := part((stems.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh, Vector3.ZERO)
	wood.material_override = FinaleFigures.stone(Color("#a99d74"), 0.9, 0.0, 0.3, Color("#2c2f1c"))
	stems.free()


func _green(root: Color, tip: Color, tall: float) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = GRASS
	made.set_shader_parameter(&"root", root)
	made.set_shader_parameter(&"tip", tip)
	made.set_shader_parameter(&"tall", tall)
	return made


func _at(from: Array, i: int) -> Vector3:
	return Vector3(from[i], from[i + 1], from[i + 2])


func _many(mesh: Mesh, places: Array[Transform3D], material: Material, chances := 0) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = chances > 0
	many.mesh = mesh
	many.instance_count = places.size()
	var dice := RandomNumberGenerator.new()
	dice.seed = maxi(chances, 1)
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
		if chances > 0:
			many.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## Seven blades, each of two bent pieces and a point.
func _tuft() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i: int in 7:
		var turn := Basis(Vector3.UP, dice.randf() * TAU)
		var foot := Vector3(dice.randf_range(-0.07, 0.07), 0, dice.randf_range(-0.07, 0.07))
		var tall := dice.randf_range(0.2, 0.42)
		var lean := dice.randf_range(0.02, 0.12)
		var wide := dice.randf_range(0.006, 0.011)
		var row: Array[Vector3] = []
		for at: Vector2 in [Vector2(0, 1), Vector2(0.55, 0.8)]:
			for side: float in [-1.0, 1.0]:
				row.append(foot + turn * Vector3(side * wide * at.y, at.x * tall, lean * at.x * at.x))
		row.append(foot + turn * Vector3(0, tall, lean))
		for corner: int in [0, 1, 2, 1, 3, 2, 2, 3, 4]:
			tool.set_normal(turn * Vector3.BACK)
			tool.set_color(Color.WHITE)
			tool.add_vertex(row[corner])
	return tool.commit()


func _petal(tool: SurfaceTool, basis_: Basis, at: Vector3, long: float, wide: float, up: float, color: Color, inner: Color) -> void:
	var points: Array[Vector3] = [Vector3.ZERO, Vector3(-wide, up * 0.55, long * 0.6), Vector3(wide, up * 0.55, long * 0.6), Vector3(0, up, long)]
	var normal := (basis_ * Vector3(0, 1, -up / long)).normalized()
	for corner: int in [0, 1, 2, 1, 3, 2]:
		tool.set_normal(normal)
		tool.set_color(inner if corner == 0 else color)
		tool.add_vertex(at + basis_ * points[corner])


## A stem with a leaf or two and one open flower: white with six petals, or gold with five.
func _flower(kind: int) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var green := Color("#4d7a30")
	var tall := 0.36 if kind == 0 else 0.27
	for side: Vector3 in [Vector3(0.0035, 0, 0), Vector3(0, 0, 0.0035)]:
		for corner: Vector3 in [-side, side, side + Vector3.UP * tall, -side, side + Vector3.UP * tall, -side + Vector3.UP * tall]:
			tool.set_normal(Vector3.UP)
			tool.set_color(green)
			tool.add_vertex(corner)
	for i: int in 2:
		_petal(tool, Basis(Vector3.UP, i * 2.6 + 0.4), Vector3(0, 0.05 + i * 0.05, 0), 0.1, 0.012, 0.07, green, green)
	var count := 6 if kind == 0 else 5
	for i: int in count:
		_petal(tool, Basis(Vector3.UP, TAU * i / count), Vector3(0, tall, 0), 0.05 if kind == 0 else 0.036, 0.016, 0.022, WHITE if kind == 0 else GOLD, Color("#e8c45a") if kind == 0 else Color("#c46a10"))
	for i: int in 3:
		_petal(tool, Basis(Vector3.UP, TAU * i / 3.0 + 0.3), Vector3(0, tall + 0.004, 0), 0.012, 0.006, 0.012, Color("#f0b429"), Color("#f0b429"))
	return tool.commit()


func _bloom() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: int in 2:
		for i: int in 5:
			_petal(tool, Basis(Vector3.UP, TAU * (i + ring * 0.5) / 5.0), Vector3.ZERO, 0.062 - ring * 0.02, 0.025 - ring * 0.006, 0.022 + ring * 0.018, WHITE, Color("#f1dba0"))
	for i: int in 4:
		_petal(tool, Basis(Vector3.UP, TAU * i / 4.0), Vector3(0, 0.006, 0), 0.012, 0.005, 0.022, Color("#eeb02c"), Color("#c98a1a"))
	return tool.commit()


## A pointed leaf folded along its middle, one meter long along +Y.
func _leaf(wide: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points: Array[Vector3] = [Vector3.ZERO, Vector3(-wide * 0.86, 0.26, 0.07), Vector3(wide * 0.86, 0.26, 0.07), Vector3(-wide * 0.84, 0.62, 0.1), Vector3(wide * 0.84, 0.62, 0.1), Vector3(0, 0.45, 0), Vector3(0, 1, 0.12)]
	for corners: Array in [[0, 1, 5], [0, 5, 2], [1, 3, 5], [5, 4, 2], [3, 6, 5], [5, 6, 4]]:
		for corner: int in corners: # The two halves lean, and are round in themselves.
			var normal := Vector3(-signf(points[corner].x) * 0.55, 0.12 - points[corner].y * 0.3, 1.0).normalized()
			tool.set_normal(normal)
			tool.set_color(Color.WHITE)
			tool.add_vertex(points[corner])
	return tool.commit()


# Water.

func _run_stream() -> void:
	var raw: Array = _places.stream
	var bed := Curve3D.new()
	var points: Array[Vector3] = []
	for i: int in range(0, raw.size(), 3):
		points.append(_at(raw, i) + Vector3(0, 0.115, 0))
	var last := points[-1]
	points[-1] = Vector3(last.x, points[-2].y - 0.02, last.z) # The land has fallen away below it here.
	last = points[-1]
	for free: Vector3 in [Vector3(0.75, 0.25, 0.9), Vector3(1.15, 1.2, 1.35), Vector3(1.15, 2.8, 1.5), Vector3(1.35, 4.6, 1.35), Vector3(1.25, 6.8, 1.6)]:
		points.append(last + free)
	for i: int in points.size():
		var way := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		bed.add_point(points[i], -way, way)
	var brink := bed.get_closest_offset(last)
	var whole := bed.get_baked_length()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 110
	for sheet: int in 2: # A second one across it, once it is in the air.
		for i: int in steps:
			var a := whole * i / steps
			if sheet == 1 and a + whole / steps < brink:
				continue
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
				var far := whole * (i + corner.x) / steps
				var free := maxf(far - brink, 0.0) / (whole - brink)
				var way := (bed.sample_baked(far + 0.05) - bed.sample_baked(far - 0.05)).normalized()
				var side := way.cross(Vector3.UP.lerp(Vector3(0.7, 0.05, -0.6), minf(free * 3.0, 1.0))).normalized()
				if sheet == 1:
					side = side.cross(way).normalized()
				var wide := lerpf(0.31, 0.13, minf(free * 4.0, 1.0)) * (1.0 - free * 0.6)
				if sheet == 1: # It opens out of the other, without an edge of its own.
					wide *= smoothstep(brink, brink + 1.8, far)
				tool.set_uv(Vector2(corner.y, far / brink if far < brink else 1.0 + free))
				tool.set_uv2(Vector2(far, 0))
				tool.set_normal(side.cross(way).normalized())
				tool.add_vertex(bed.sample_baked(far) + side * wide * (corner.y - 0.5) * 2.0)
	var water := part(tool.commit(), Vector3.ZERO)
	var clear := ShaderMaterial.new()
	clear.shader = STREAM
	water.material_override = clear
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Drops that came off the stream, thick above the brink, and others all through the pearl.
func _add_beads() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 12
	var spots: Array[Transform3D] = []
	var brink := Vector3(5.3, 1.2, 9.9)
	for i: int in 130:
		var up := pow(dice.randf(), 1.6)
		var wide := 0.12 + up * 1.7
		var at := brink + Vector3(dice.randfn(0, wide * 0.5) - up * 3.0, up * 17.0, dice.randfn(0, wide * 0.5) + up * 3.0)
		spots.append(Transform3D(Basis.from_scale(Vector3.ONE * dice.randf_range(0.012, 0.05) * (1.0 + up)), at))
	for i: int in 330:
		var y := dice.randf_range(-25.0, 23.0)
		var a := dice.randf() * TAU
		var r := sqrt(dice.randf()) * 15.0
		var at := Vector3(sin(a) * r, y, axis(y) + cos(a) * r)
		if y > -9.0 and y < 7.0 and Vector2(at.x, at.z - 3.5).length() < 10.5:
			continue
		spots.append(Transform3D(Basis.from_scale(Vector3.ONE * lerpf(0.025, 0.16, pow(dice.randf(), 3.0))), at))
	for i: int in 26: # Near where the player will rest.
		var way := Vector3(dice.randfn(), dice.randfn() * 0.8, dice.randfn()).normalized()
		spots.append(Transform3D(Basis.from_scale(Vector3.ONE * lerpf(0.02, 0.085, pow(dice.randf(), 2.0))), D87Moon.REST + Vector3(0, 1.6, 0) + way * dice.randf_range(1.1, 3.4)))
	var ball_ := SphereMesh.new()
	ball_.radius = 1.0
	ball_.height = 2.0
	ball_.radial_segments = 20
	ball_.rings = 10
	var small := ball_.duplicate() as SphereMesh # Nobody sees the corners of these.
	small.radial_segments = 8
	small.rings = 4
	var water := ShaderMaterial.new()
	water.shader = BEAD
	var is_large := func(spot: Transform3D) -> bool: return spot.basis.x.length() > 0.06
	_many(ball_, spots.filter(is_large), water, 13)
	_many(small, spots.filter(func(spot: Transform3D) -> bool: return not is_large.call(spot)), water, 14)


# The shell.

func _add_faces() -> void:
	for i: int in WALL.size():
		var here: Array = WALL[i]
		var piece := MeshInstance3D.new()
		piece.mesh = _patch(deg_to_rad(here[1]), here[2], here[3])
		var paint := ShaderMaterial.new()
		paint.shader = FACE
		paint.set_shader_parameter(&"faces", FACES)
		paint.set_shader_parameter(&"part", Vector4((int(here[0]) % 3) / 3.0, (int(here[0]) / 3) / 2.0, 1.0 / 3.0, 0.5))
		paint.set_shader_parameter(&"depth", float(here[3]) * 0.17)
		paint.set_shader_parameter(&"presence", here[4])
		paint.set_shader_parameter(&"phase", float(i) * 1.7)
		paint.set_shader_parameter(&"tilt", deg_to_rad(here[5]))
		paint.render_priority = -10
		piece.material_override = paint
		piece.extra_cull_margin = 5.0
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(piece)
		if i == 0:
			speaker_face = paint


## A square piece of the shell, `size` meters wide and high.
func _patch(angle: float, y: float, size: float) -> Mesh:
	var steps := 52
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := Vector2(shell(angle, y).x, shell(angle, y).z - axis(y)).length()
	var place := func(u: float, v: float) -> Vector3: return shell(angle - (u - 0.5) * size / r, y + (0.5 - v) * size)
	for j: int in steps + 1:
		for i: int in steps + 1:
			var u := i / float(steps)
			var v := j / float(steps)
			var along: Vector3 = (place.call(u + 0.01, v) - place.call(u - 0.01, v)).normalized()
			var up: Vector3 = (place.call(u, v - 0.01) - place.call(u, v + 0.01)).normalized()
			tool.set_uv(Vector2(u, v))
			tool.set_normal(along.cross(up).normalized())
			tool.set_tangent(Plane(along, 1.0))
			tool.add_vertex(place.call(u, v))
	for j: int in steps:
		for i: int in steps:
			var a := j * (steps + 1) + i
			for corner: int in [a, a + 1, a + steps + 2, a, a + steps + 2, a + steps + 1]:
				tool.add_index(corner)
	return tool.commit()


# The light above.

func _add_sky() -> void:
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * 14.4
	quad.orientation = PlaneMesh.FACE_Y
	quad.flip_faces = true
	var disk := part(quad, Vector3(0, 41.3, axis(41.0)))
	var silver := ShaderMaterial.new()
	silver.shader = DISK
	disk.material_override = silver
	disk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 48
	for i: int in sides:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
			var a := TAU * (i + corner.x) / sides
			var r := lerpf(12.0, 6.0, corner.y)
			var y := lerpf(-6.0, 40.4, corner.y)
			tool.set_uv(Vector2((i + corner.x) / float(sides), corner.y))
			tool.set_normal(Vector3(sin(a), 0.1, cos(a)).normalized())
			tool.add_vertex(Vector3(sin(a) * r, y, axis(y) + cos(a) * r))
	var shaft := part(tool.commit(), Vector3.ZERO)
	var light := ShaderMaterial.new()
	light.shader = SHAFT
	shaft.material_override = light
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_add_beam(light)
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	var puffs: Array[Transform3D] = []
	for i: int in 64:
		var y := CLOUD_HEIGHT + dice.randfn(0, 1.9)
		var a := dice.randf() * TAU
		var r := sqrt(dice.randf_range(0.02, 1.0)) * 17.0
		puffs.append(Transform3D(Basis.from_scale(Vector3.ONE * dice.randf_range(3.6, 7.0)), Vector3(sin(a) * r, y, axis(y) + cos(a) * r)))
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2, 2)
	var white := ShaderMaterial.new()
	white.shader = CLOUD
	white.set_shader_parameter(&"middle", CLOUD_HEIGHT)
	_many(sheet, puffs, white, 7)


## A narrow light that falls on the end of the tongue.
func _add_beam(like: ShaderMaterial) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 32:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
			var a := TAU * (i + corner.x) / 32.0
			var way := Vector3(sin(a), 0, cos(a))
			tool.set_uv(Vector2((i + corner.x) / 32.0, 0.93 * (1.0 - corner.y)))
			tool.set_normal(way)
			tool.add_vertex(TIP + way * lerpf(0.85, 1.5, corner.y) + Vector3(0, -0.1, 0).lerp(Vector3(0.5, 15.0, 3.4), corner.y))
	var beam := part(tool.commit(), Vector3.ZERO)
	var gold := like.duplicate() as ShaderMaterial
	gold.set_shader_parameter(&"color", Color(1.0, 0.88, 0.62))
	gold.set_shader_parameter(&"energy", 0.16)
	beam.material_override = gold
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_petals() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 21
	var starts: Array[Transform3D] = []
	for i: int in 460: # Most from the end of the tongue, so that they mark it.
		var at := TIP + Vector3(dice.randfn(0, 0.3), -0.05, dice.randfn(-0.1, 0.3))
		if i % 4 == 0: # Some from all round the brink.
			var a := dice.randf_range(-1.9, 1.9)
			at = Vector3(sin(a) * 6.0, 0.4, 2.4 + cos(a) * 5.4)
		starts.append(Transform3D(Basis(), at))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_petal(tool, Basis(), Vector3(0, 0, -0.025), 0.05, 0.016, 0.014, WHITE, Color("#f0dfae"))
	var paint := ShaderMaterial.new()
	paint.shader = PETAL
	var many := _many(tool.commit(), starts, paint, 22)
	many.custom_aabb = AABB(Vector3(-16, -2, -6), Vector3(32, 46, 44))
	# A thicker stream of them just over the tongue.
	starts.clear()
	for i: int in 170:
		starts.append(Transform3D(Basis(), TIP + Vector3(dice.randfn(0, 0.35), -0.05, dice.randfn(-0.25, 0.45))))
	var quick := paint.duplicate() as ShaderMaterial
	quick.set_shader_parameter(&"speed", 0.06)
	quick.set_shader_parameter(&"top", 11.0)
	quick.set_shader_parameter(&"size", 1.45)
	_many(many.multimesh.mesh, starts, quick, 23).custom_aabb = AABB(Vector3(-12, -2, 2), Vector3(24, 16, 26))


## Specks that drift to where the player should turn, and a few of the blessed.
func _add_lights() -> void:
	var motes := FinaleMotes.new()
	motes.color = Color(1.0, 0.9, 0.68)
	add_child(motes)
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	var places: Array[Vector3] = []
	for i: int in 46:
		var y := dice.randf_range(-17.0, 21.0)
		var a := dice.randf() * TAU
		var wall := shell(a, y)
		places.append(wall.lerp(Vector3(0, y, axis(y)), dice.randf_range(0.12, 0.4)))
	for at: Vector3 in [Vector3(2.4, 1.2, 1.4), Vector3(-2.9, 0.4, 2.0), Vector3(1.6, 3.0, 3.2), Vector3(-2.2, 3.4, 3.6)]:
		places.append(D87Moon.REST + at)
	var souls := FinaleSouls.crowd(places, Color("#e9ecff"), 0.62, 5)
	souls.value(&"drift", 0.5)
	souls.value(&"speed", 0.5)
	add_child(souls)
	souls.roam(Vector3(0, 2, 16), 30.0)
