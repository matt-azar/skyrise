class_name P82View
extends Prop
## What the smoke hides: the mountain across the bay with trees on its terraces and the garden on its top,
## surf along the beach far below, clouds and their shadows, grass and flowers at hand, and doves.

const LEAF := preload("res://game/props/finale/purgatorio/p82_leaf.gdshader")
const SHADOW := preload("res://game/props/finale/purgatorio/p82_shadow.gdshader")
const CLOUD := preload("res://game/props/finale/purgatorio/p82_cloud.gdshader")
const SPRAYS := preload("res://game/props/finale/purgatorio/p82_olive.gdshader")
const OLIVE := "res://art/models/p82_olive/p82_olive.glb" ## Not preloaded: see "Code" in CLAUDE.md.
const SURF := preload("res://game/props/finale/purgatorio/p82_surf.gdshader")
const BIRD := preload("res://game/props/finale/purgatorio/p82_bird.gdshader")
const CLOUDS := preload("res://art/textures/purgatorio_air/clouds.png")
const SPOTS := "res://data/finale/p82_plants.json"
const OLIVES: Array[Vector4] = [Vector4(5.7, -41.6, 1.0, 20), Vector4(-7.6, -40.2, 1.12, 150), Vector4(4.05, 25.2, 1.05, 250)] ## x, z, size and turn. The same as in tools/finale/land/p82.py.
const CYPRESS := preload("res://game/props/finale/purgatorio/p82_cypress.gdshader")
const CYPRESSES: Array[Vector4] = [Vector4(-4.4, -43.9, 6.6, 0.55), Vector4(-3.1, -44.6, 5.0, 0.46), Vector4(8.3, -33.2, 7.2, 0.60), Vector4(4.0, -20.9, 6.4, 0.52), Vector4(3.5, -5.6, 7.0, 0.58), Vector4(3.7, 27.6, 6.4, 0.55)] ## x, z, how high and how wide.
const SEA := -120.0
const STRIP := 9.0
const FLOWERS: Array[Color] = [Color("#f2efe6"), Color("#e8c24a"), Color("#8f6fc4"), Color("#d9738c")]
const DRIFTING: Array[Array] = [ # Where the clouds hang, how wide and how high they are.
	[-206, 140, -200, 150, 44], [-77, 96, -316, 170, 48], [-246, 44, -133, 190, 56], [-5, 14, -390, 230, 64], [-84, -34, -176, 260, 66], [-225, 226, -306, 130, 34], [-16, 170, -502, 190, 56], [84, 60, -493, 260, 70],
	[140, -40, -380, 200, 60], [260, 10, -200, 230, 70], [220, -70, 60, 200, 54], [420, -30, -80, 300, 90], [60, 130, -620, 260, 80], [330, -60, 220, 260, 70]]

var _spots: Dictionary = {}
var _cypress: ArrayMesh
var _olive: PackedScene
var _low: Array[MultiMeshInstance3D] = [] ## Grass and shrubs.
var _woods: Array[MultiMeshInstance3D] = [] ## The trees of the far mountain, the round ones first.
var _birds: MultiMeshInstance3D
var _far: Array[Node3D] = [] ## What nobody sees from inside the smoke.
var _behind: Array[Node3D] = [] ## What nobody sees before the first rope has cleared the sky.


static func of(node: Node) -> P82View:
	return node.get_tree().get_first_node_in_group(&"p82_view") as P82View


func prepare() -> void:
	_spots = Building.read_json(SPOTS)
	_cypress = _grow_cypress()
	_olive = load(OLIVE) as PackedScene


func _ready() -> void:
	add_to_group(&"p82_view")
	if _spots.is_empty():
		prepare()
	_add_trees()
	_add_grass()
	_add_olives()
	_add_cypresses()
	_add_shrubs()
	stand(0)
	_add_surf()
	_add_clouds()
	_add_birds()
	Settings.graphics_changed.connect(_thin)
	_thin()


## Whether what lies beyond the terrace is drawn.
func show_far(on: bool, behind: bool) -> void:
	var reach := 34.0 if on else 13.0
	for node: MultiMeshInstance3D in _low:
		if node.visibility_range_end != reach:
			node.visibility_range_end = reach
	for node: Node3D in _far:
		if node.visible != on:
			node.visible = on
	for node: Node3D in _behind:
		if node.visible != behind:
			node.visible = behind


## Whether `show_far` shows and hides it.
func is_far_off(node: Node3D) -> bool:
	return node in _far or node in _behind


## On Low less grass, which is strewn at random, and plainer trees far away.
func _thin() -> void:
	var low: bool = Settings.in_use().finale_detail < 0.25
	for node: MultiMeshInstance3D in _low:
		var many := node.multimesh
		many.visible_instance_count = ceili(many.instance_count * 0.6) if low else -1
	for kind: int in _woods.size():
		_woods[kind].multimesh.mesh = _tree(kind == 0, low)


## The doves come once the smoke has gone.
func fly(slowly := true) -> void:
	_birds.show()
	if slowly:
		sound("cathedral_bells_flap", Vector3(5, 1, -24), -2.0)


func _leaf(root: Color, tip: Color, tall: float, sway: float, smoky: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = LEAF
	material.set_shader_parameter(&"root", root)
	material.set_shader_parameter(&"tip", tip)
	material.set_shader_parameter(&"tall", tall)
	material.set_shader_parameter(&"sway", sway)
	material.set_shader_parameter(&"smoky", 1.0 if smoky else 0.0)
	P82Smoke.of(self).share(material)
	return material


func _many(mesh: Mesh, places: Array[Transform3D], colors: Array[Color], material: Material, box_: AABB) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
		many.set_instance_custom_data(i, colors[i] if not colors.is_empty() else Color(0, 0, 0, 0))
	many.custom_aabb = box_
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _add_trees() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 82
	for kind: int in 2:
		var places: Array[Transform3D] = []
		var box_ := AABB()
		for tree: Array in _spots.trees:
			if int(tree[4]) != kind:
				continue
			var tall := float(tree[3])
			var wide := tall * (dice.randf_range(0.85, 1.15) if kind == 0 else dice.randf_range(0.8, 1.1))
			var at := Vector3(tree[0], float(tree[1]) - 0.4, tree[2])
			places.append(Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3(wide, tall, wide)), at))
			box_ = AABB(at, Vector3.ONE) if places.size() == 1 else box_.expand(at)
		var material := _leaf(Color("#1c2a12"), Color("#6f8a35") if kind == 0 else Color("#33502a"), 1.0, 0.0, false)
		material.set_shader_parameter(&"through", 0.15)
		_woods.append(_many(_tree(kind == 0), places, [], material, box_.grow(12.0)))
		_behind.append(_woods[kind])


## A tree of two or three hundred meters away: round for the garden, pointed for the terraces.
func _tree(round_: bool, plain := false) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline: Array[Vector2] = [Vector2(0.03, 0.0), Vector2(0.05, 0.22), Vector2(0.36, 0.34), Vector2(0.46, 0.55), Vector2(0.36, 0.80), Vector2(0.0, 1.0)]
	if not round_:
		outline = [Vector2(0.02, 0.0), Vector2(0.10, 0.12), Vector2(0.14, 0.35), Vector2(0.10, 0.68), Vector2(0.0, 1.0)]
	var noise := FastNoiseLite.new()
	noise.frequency = 1.4
	var sides := 7 if round_ else 5
	if plain:
		sides = 5 if round_ else 4
		outline.remove_at(1)
	var index := 0
	for ring: Vector2 in outline:
		for i: int in sides:
			var a := TAU * (i + 0.5 * (index % 2)) / sides
			var way := Vector3(cos(a), 0, sin(a))
			var r := ring.x * (1.0 + 0.55 * noise.get_noise_3dv(way * 1.2 + Vector3(0, ring.y * 3.0, 0)))
			tool.set_color(Color.WHITE)
			tool.set_normal((way * 1.0 + Vector3.UP * (ring.y * 1.6 - 0.5)).normalized())
			tool.add_vertex(way * r + Vector3.UP * ring.y)
		index += 1
	for ring: int in outline.size() - 1:
		for i: int in sides:
			var a := ring * sides + i
			var b := ring * sides + (i + 1) % sides
			for corner: int in [a, a + sides, b, b, a + sides, b + sides]:
				tool.add_index(corner)
	return tool.commit()


func _add_grass() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var blade := _tuft(8, 0.26, 0.011, false)
	var flower := _tuft(5, 0.24, 0.006, true)
	var green := _leaf(Color("#4a4a20"), Color("#a8a452"), 0.26, 0.07, true)
	var stalk := _leaf(Color("#3f4a22"), Color("#93a04c"), 0.26, 0.06, true)
	# In strips over the terrace, so that those far off and behind the player are not drawn.
	var strips: Dictionary[int, Array] = {}
	for spot: Array in _spots.grass:
		strips.get_or_add(floori(float(spot[2]) / STRIP), []).append(spot)
	for strip: int in strips:
		var places: Array[Transform3D] = []
		var flowers: Array[Transform3D] = []
		var colors: Array[Color] = []
		for spot: Array in strips[strip]:
			var at := Vector3(spot[0], float(spot[1]) - 0.015, spot[2])
			var basis_ := Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * dice.randf_range(0.55, 1.25))
			if places.size() % 6 == 5:
				flowers.append(Transform3D(basis_, at + Vector3(dice.randf_range(-0.1, 0.1), 0, dice.randf_range(-0.1, 0.1))))
				colors.append(FLOWERS[int(spot[3])])
			places.append(Transform3D(basis_, at))
		var box_ := AABB(Vector3(-24, -1, strip * STRIP - 0.5), Vector3(38, 3, STRIP + 1.0))
		for node: MultiMeshInstance3D in [_many(blade, places, [], green, box_), _many(flower, flowers, colors, stalk, box_)] as Array[MultiMeshInstance3D]:
			_low.append(node)


## Old olive trees, the tree of peace.
func _add_olives() -> void:
	var bark := ShaderMaterial.new()
	bark.shader = SPRAYS
	bark.set_shader_parameter(&"bark", 1.0)
	var leaves := ShaderMaterial.new()
	leaves.shader = SPRAYS
	P82Smoke.of(self).share(bark)
	P82Smoke.of(self).share(leaves)
	var model := _olive.instantiate()
	for olive: Vector4 in OLIVES:
		var tree := pivot(Vector3(olive.x, 0, olive.y))
		tree.rotation.y = deg_to_rad(olive.w)
		tree.scale = Vector3.ONE * olive.z
		for id: String in ["bark", "leaves"]:
			var node := part((model.find_child(id) as MeshInstance3D).mesh, Vector3.ZERO, tree)
			node.material_override = bark if id == "bark" else leaves
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var solid := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.36 * olive.z
		shape.height = 3.0
		solid.shape = shape
		solid.position = tree.position + Vector3.UP * 1.5
		add_child(solid)
	model.free()


## A cypress one meter high: many small flames of leaves that lie close to the stem, over a dark heart.
func _grow_cypress() -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var places := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var index := PackedInt32Array()
	var sun := Vector3(0.74, 0.60, 0.40).normalized()
	var spindle := func(y: float) -> float: return 0.12 + 0.88 * pow(maxf(sin(pow(clampf(y, 0.0, 1.0), 0.62) * PI), 0.0), 0.7)
	for ring: int in 13:
		for k: int in 9:
			var a := TAU * k / 8.0
			var y := 0.02 + 0.94 * ring / 12.0
			var way := Vector3(cos(a), 0.2, sin(a)).normalized()
			places.append(Vector3(cos(a), 0, sin(a)) * (spindle.call(y) as float) * (0.70 if ring < 12 else 0.0) + Vector3.UP * y)
			normals.append(way)
			colors.append(Color(0.30, 0.4, 0.5, 1.0))
			uvs.append(Vector2(0.5, 0.0))
			if ring < 12 and k < 8:
				var at := ring * 9 + k
				index.append_array([at, at + 9, at + 1, at + 1, at + 9, at + 10])
	for i: int in 1600:
		var y := pow(dice.randf(), 0.85) * 0.97
		var a := dice.randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		var side := out.cross(Vector3.UP).rotated(out, dice.randf_range(-0.35, 0.35))
		var r := (spindle.call(y) as float) * dice.randf_range(0.66, 1.0)
		var long_ := dice.randf_range(0.022, 0.050)
		var wide := dice.randf_range(0.055, 0.10)
		var first := places.size()
		var lit := clampf(0.55 + 0.6 * out.dot(sun), 0.12, 1.0)
		for k: int in 3:
			var t := k / 2.0
			var there := out * (r + 0.13 * t * (1.0 - 0.35 * t)) * (1.0 if y + long_ * t < 0.97 else 0.5) + Vector3.UP * (y + long_ * t)
			for s: float in [-1.0, 1.0]:
				places.append(there + side * s * wide * [0.55, 1.0, 0.35][k])
				normals.append((out + side * s * 0.45 + Vector3.UP * 0.25).normalized())
				colors.append(Color(0.45 + 0.55 * t, lit, float(i % 97) / 97.0, t))
				uvs.append(Vector2(s * 0.5 + 0.5, t))
		index.append_array([first, first + 2, first + 1, first + 1, first + 2, first + 3, first + 2, first + 4, first + 3, first + 3, first + 4, first + 5])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = places
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _add_cypresses() -> void:
	var leaves := ShaderMaterial.new()
	leaves.shader = CYPRESS
	P82Smoke.of(self).share(leaves)
	var bark := FinaleFigures.stone(Color("#5a4a3a"), 0.95, 0.0, 0.0)
	bark.shader = P82Smoke.STONE
	FinaleFigures.carve(bark)
	P82Smoke.of(self).share(bark)
	for i: int in CYPRESSES.size():
		var tree := CYPRESSES[i]
		var node := part(_cypress, Vector3(tree.x, 0.10, tree.y))
		node.material_override = leaves
		node.visibility_range_end = 0.0
		node.rotation.y = i * 1.9
		node.scale = Vector3(tree.w, tree.z, tree.w)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var stem := part(Blocks.cylinder_mesh(Vector3(0.17, 0.7, 0.17), "#ffffff"), Vector3(tree.x, 0.2, tree.y))
		stem.material_override = bark
		var solid := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = tree.w * 0.75
		shape.height = 3.0
		solid.shape = shape
		solid.position = Vector3(tree.x, 1.5, tree.y)
		add_child(solid)


## Rosemary, in low dark cushions at the foot of the cliff and of the parapet.
func _add_shrubs() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 17
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_color(Color.WHITE)
	for i: int in 80:
		var a := dice.randf() * TAU
		var lean := sqrt(dice.randf())
		var out := Vector3(cos(a), 0, sin(a))
		var way := (Vector3.UP * (1.05 - lean * 0.75) + out * lean).normalized()
		var side := way.cross(Vector3(dice.randf() - 0.5, dice.randf() - 0.5, dice.randf() - 0.5)).normalized() * 0.011
		var foot := out * 0.16 * lean
		var tip := foot + way * dice.randf_range(0.30, 0.44)
		var bend := foot.lerp(tip, 0.6) + out * 0.02
		tool.set_normal((way + out * 0.5).normalized())
		for corner: Vector3 in [foot - side * 0.4, foot + side * 0.4, bend + side, foot - side * 0.4, bend + side, bend - side, bend - side, bend + side, tip] as Array[Vector3]:
			tool.add_vertex(corner)
	var mesh := tool.commit()
	var strips: Dictionary[int, Array] = {}
	var last := Vector2(99, 99)
	for spot: Array in _spots.grass:
		var by_wall := absf(float(spot[0]) + 5.0) < 1.6
		if dice.randf() > (0.13 if by_wall else 0.045) or last.distance_to(Vector2(spot[0], spot[2])) < 0.5:
			continue
		last = Vector2(spot[0], spot[2])
		strips.get_or_add(floori(last.y / STRIP), []).append(Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3(1, dice.randf_range(0.8, 1.15), 1) * dice.randf_range(0.7, 1.55)), Vector3(last.x, float(spot[1]) - 0.03, last.y)))
	var green := _leaf(Color("#1c2415"), Color("#7c8c69"), 0.42, 0.03, true)
	for strip: int in strips:
		var places: Array[Transform3D] = []
		places.assign(strips[strip])
		_low.append(_many(mesh, places, [], green, AABB(Vector3(-24, -1, strip * STRIP - 0.5), Vector3(38, 3, STRIP + 1.0))))


## Tells the ground what stands on it, for the shadows it draws: the row is worked out there, and
## `ropes` is how many of them lie in coils.
func stand(ropes: int) -> void:
	var there: Array[Vector4] = [Vector4(P82People.MARCO.x, P82People.MARCO.z, 1.8, 0.36), Vector4(P82Finds.BELL.x, P82Finds.BELL.z - 0.62, 2.5, -0.13), Vector4(P82Finds.BELL.x, P82Finds.BELL.z + 0.62, 2.5, -0.13),
			Vector4(P82Finds.BRAZIER.x, P82Finds.BRAZIER.z, 0.95, -0.36)]
	for i: int in 4:
		var along := Vector3(-0.66 + 0.44 * i, 0, 0).rotated(Vector3.UP, deg_to_rad(38.0))
		there.append(Vector4(P82Finds.BENCH.x + along.x, P82Finds.BENCH.z + along.z, 0.47, -0.27))
	for ring: Vector3 in P82Release.RINGS:
		if ring.y < 1.0:
			there.append(Vector4(P82Knot.MIDDLE.x - sin(ring.x) * (ring.z + 0.2), P82Knot.MIDDLE.z + cos(ring.x) * (ring.z + 0.2), 0.88, -0.22))
	for i: int in ropes:
		var coil := P82Knot.MIDDLE + P82Knot.coil_middle(i)
		there.append(Vector4(coil.x, coil.z, 0.30, -0.86))
	var many := there.size()
	there.resize(24)
	var trees: Array[Vector4] = CYPRESSES.duplicate()
	trees.resize(8)
	var ground := FinaleGround.of(self).material_of("p82_floor")
	ground.set_shader_parameter(&"standing", there)
	ground.set_shader_parameter(&"standing_count", many)
	ground.set_shader_parameter(&"trees", trees)
	ground.set_shader_parameter(&"trees_count", CYPRESSES.size())


func _tuft(blades: int, tall: float, wide: float, blooms: bool) -> ArrayMesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = blades
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in blades:
		var a := TAU * (i + dice.randf() * 0.7) / blades
		var way := Vector3(cos(a), 0, sin(a))
		var side := way.cross(Vector3.UP)
		var high := tall * dice.randf_range(0.6, 1.0)
		var lean := dice.randf_range(0.10, 0.42) * high
		var foot := way * dice.randf_range(0.0, 0.035)
		var points: Array[Vector3] = []
		for k: int in 3:
			var t := k / 3.0
			var middle := foot + way * lean * t * t + Vector3.UP * high * (t - 0.12 * t * t)
			points.append(middle - side * wide * (1.0 - t * 0.55))
			points.append(middle + side * wide * (1.0 - t * 0.55))
		var tip := foot + way * lean + Vector3.UP * high * 0.88
		points.append(tip)
		tool.set_normal((way * 0.4 + Vector3.UP).normalized())
		tool.set_color(Color.WHITE)
		for corner: int in [0, 1, 2, 2, 1, 3, 2, 3, 4, 4, 3, 5, 4, 5, 6]:
			tool.add_vertex(points[corner])
		if blooms:
			tool.set_color(Color.BLACK)
			for k: int in 5:
				var b := TAU * k / 5.0
				var out := Vector3(cos(b), 0.35, sin(b)) * 0.026
				var next := Vector3(cos(b + 0.9), 0.35, sin(b + 0.9)) * 0.026
				tool.add_vertex(tip)
				tool.add_vertex(tip + out)
				tool.add_vertex(tip + next)
	return tool.commit()


func _shade(strength: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADOW
	material.set_shader_parameter(&"clouds", CLOUDS)
	material.set_shader_parameter(&"strength", strength)
	return material


func _add_surf() -> void:
	var land := (load(FinaleGround.LAND % "p82_surf") as PackedScene).instantiate()
	for piece: Node in land.find_children("part_*", "MeshInstance3D", true, false):
		var foam := part((piece as MeshInstance3D).mesh, Vector3.ZERO)
		var material := ShaderMaterial.new()
		material.shader = SURF
		material.set_shader_parameter(&"clouds", CLOUDS)
		foam.material_override = material
		_behind.append(foam)
		foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	land.free()
	# Clouds throw their shadows on the far land and on the water.
	var ground := FinaleGround.of(self)
	var shade := _shade(0.32)
	for node: Node in ground.find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).material_override in [ground.material_of("p82_far"), ground.material_of("p82_shore")]:
			(node as MeshInstance3D).material_overlay = shade
			_far.append(node)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 9000.0
	var water := part(plane, Vector3(0, SEA + 1.2, 0))
	var over := _shade(0.42)
	over.set_shader_parameter(&"ends", 4400.0)
	over.render_priority = -4
	_far.append(water)
	water.material_override = over
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_clouds() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var places: Array[Transform3D] = []
	var which: Array[Color] = []
	for i: int in DRIFTING.size():
		var cloud := DRIFTING[i]
		places.append(Transform3D(Basis.from_scale(Vector3(cloud[3], cloud[4], 1)), Vector3(cloud[0], cloud[1], cloud[2])))
		which.append(Color(fposmod(i * 0.377, 1.0), 0, 0, 0))
	var material := ShaderMaterial.new()
	material.shader = CLOUD
	material.set_shader_parameter(&"clouds", CLOUDS)
	material.render_priority = -2
	_far.append(_many(quad, places, which, material, AABB(Vector3(-900, -200, -900), Vector3(1800, 600, 1400))))


func _add_birds() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for side: float in [-1.0, 1.0]:
		tool.set_color(Color.WHITE)
		for at: Vector3 in [Vector3(0.03, 0, 0.09), Vector3(0.03, 0, -0.08), Vector3(0.17, 0, -0.05), Vector3(0.03, 0, 0.09), Vector3(0.17, 0, -0.05), Vector3(0.18, 0, 0.08),
				Vector3(0.18, 0, 0.08), Vector3(0.17, 0, -0.05), Vector3(0.34, 0, -0.07)] as Array[Vector3]:
			tool.add_vertex(at * Vector3(side, 1, 1))
		tool.set_color(Color(0.85, 0.85, 0.85))
		for at: Vector3 in [Vector3(0, 0.03, 0.17), Vector3(0.045, 0, 0.02), Vector3(0, 0.035, -0.10), Vector3(0, 0.0, -0.08), Vector3(0.05, 0, -0.26), Vector3(0, 0, -0.24), Vector3(0, -0.035, 0.03), Vector3(0.045, 0, 0.02), Vector3(0, 0, -0.14),
				Vector3(0, -0.035, 0.03), Vector3(0, 0.03, 0.17), Vector3(0.045, 0, 0.02)] as Array[Vector3]:
			tool.add_vertex(at * Vector3(side, 1, 1))
	var places: Array[Transform3D] = []
	var which: Array[Color] = []
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	for i: int in 17:
		places.append(Transform3D.IDENTITY)
		which.append(Color(i * 0.21 + dice.randf() * 0.1, dice.randf(), dice.randf(), dice.randf()))
	var material := ShaderMaterial.new()
	material.shader = BIRD
	_birds = _many(tool.commit(), places, which, material, AABB(Vector3(-40, -10, -70), Vector3(100, 40, 100)))
	_birds.hide()
