class_name P86Garden
extends Prop
## The garden on the top of the mountain: "the heavenly forest dense and living-green". Trees,
## grass, flowers, two streams, birds, petals and beams of light. tools/finale/p86_garden.py
## plants it. Trees near the eye are drawn in full and the rest plainly.

const FOLDER := "res://game/props/finale/purgatorio/p86_%s.gdshader"
const PICTURE := "res://art/textures/p86_leaves/%s.png"
const TREES := "res://art/models/finale_rock/p86_trees.glb"
const PLANTS := "res://data/finale/p86_plants.gz"
const FLOATS := 16 ## For each plant.
const FULL := 21.0 ## Meters within which a tree is drawn in full.
const FULL_ON_LOW := 12.0 ## On Low a tree this far away is a few dots a leaf.
const GRASS_FULL := 14.5
const GRASS_FULL_ON_LOW := 10.0 ## No less, or the patch under the player would be a plain one.
const GRASS_ENDS := 50.0
const FLOWERS_END := 42.0
const KINDS: Array[String] = ["pine_a", "pine_b", "oak_a", "oak_b", "laurel", "bush_a", "bush_b"]
const TRUNKS := {"pine_a": 0.36, "pine_b": 0.36, "oak_a": 0.55, "oak_b": 0.52, "laurel": 0.2}
## Where birds are at first: x, z. The first ones sit by the way, and leave when somebody comes near.
const FEEDING: Array[Vector2] = [Vector2(45.6, -1.6), Vector2(46.2, -2.2), Vector2(44.9, -2.4), Vector2(45.4, -3.0), Vector2(65.6, 19.9), Vector2(66.4, 20.4), Vector2(67.3, 20.1), Vector2(66.0, 20.9), Vector2(108.2, 6.4), Vector2(109.0, 5.7), Vector2(109.7, 6.6)]
const ALOFT := 9

static var _heights := PackedFloat32Array()
static var _west := 0
static var _north := 0
static var _wide := 0

var lethe := ShaderMaterial.new()
var eunoe := ShaderMaterial.new()
var petals := ShaderMaterial.new()

var _data: Dictionary = {}
var _floats := PackedFloat32Array()
var _trees: Dictionary[String, Array] = {} # Transform3D for each kind.
var _drawn: Dictionary[String, MultiMesh] = {}
var _looked_from := Vector3(1000, 0, 0)
var _leaf := ShaderMaterial.new()
var _barks: Array[ShaderMaterial] = []
var _flower_paints: Array[ShaderMaterial] = []
var _birds := MultiMesh.new()
var _bird_state: Array[Dictionary] = []
var _time := 0.0
var _bloom := -1.0
var _scene: P86Scene
var _sown: Array[Array] = [[], []] # The patches in full, and those drawn plainly from farther away.
var _full := FULL


static func of(node: Node) -> P86Garden:
	return node.get_tree().get_first_node_in_group(&"p86_garden") as P86Garden


## How high the ground is at a place of the garden.
static func height(at: Vector2) -> float:
	_read_heights()
	var x := clampf(at.x - _west, 0.0, _wide - 1.001)
	var z := clampf(at.y - _north, 0.0, _heights.size() / _wide - 1.001)
	var i := int(z) * _wide + int(x)
	var u := x - floorf(x)
	var a := lerpf(maxf(_heights[i], 11.0), maxf(_heights[i + 1], 11.0), u)
	var b := lerpf(maxf(_heights[i + _wide], 11.0), maxf(_heights[i + _wide + 1], 11.0), u)
	return lerpf(a, b, z - floorf(z))


static func is_ground(at: Vector2) -> bool:
	_read_heights()
	var x := roundi(at.x) - _west
	var z := roundi(at.y) - _north
	return x >= 0 and z >= 0 and x < _wide and z < _heights.size() / _wide and _heights[z * _wide + x] > 0.0


static func _read_heights() -> void:
	if not _heights.is_empty():
		return
	var ground: Dictionary = P86Scene.data().ground
	_west = int(ground.west)
	_north = int(ground.north)
	_wide = int(ground.wide)
	_heights = PackedFloat32Array(ground.heights as Array)


static func paint(shader: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load(FOLDER % shader) as Shader
	return material


## A mesh of one of the models of tools/finale/p86_things.py or p86_garden.py.
static func mesh_of(path: String, node: String) -> Mesh:
	var scene := (load(path) as PackedScene).instantiate()
	var result := (scene.find_child(node, true, false) as MeshInstance3D).mesh
	scene.free()
	return result


## Reads the plants, on the thread that reads the floor.
func prepare() -> void:
	_data = P86Scene.data()
	_read_heights()
	var raw := FileAccess.get_file_as_bytes(PLANTS)
	var count := 0
	for patch: Array in _data.patches:
		count += int(patch[3])
	_floats = raw.decompress(count * FLOATS * 4, FileAccess.COMPRESSION_GZIP).to_float32_array()


func _ready() -> void:
	add_to_group(&"p86_garden")
	if _data.is_empty():
		prepare()
	_scene = P86Scene.of(self)
	var top := to_global(Vector3(0, P86Scene.TOP, 0)).y
	var map := load(PICTURE % "ground") as Texture2D
	_paint_ground(map, top)
	_leaf = paint("leaf")
	_leaf.set_shader_parameter(&"leaves", load(PICTURE % "leaves"))
	for bark: String in ["odd_bark", "greenhouse_bark"]:
		var material := paint("bark")
		material.set_shader_parameter(&"bark", load("res://art/textures/%s/color.jpg" % bark))
		material.set_shader_parameter(&"bark_normal", load("res://art/textures/%s/normal.jpg" % bark))
		material.set_shader_parameter(&"tint", Color("#e8b89a") if bark == "odd_bark" else Color("#d8c8b0"))
		_barks.append(material)
	for material: ShaderMaterial in [_leaf, lethe, eunoe, _barks[0], _barks[1]] as Array[ShaderMaterial]:
		material.set_shader_parameter(&"ground_map", map)
		material.set_shader_parameter(&"top", top)
	_plant_trees()
	await FloorManager.breathe(self)
	_sow(map, top)
	await FloorManager.breathe(self)
	_fit_to_graphics()
	Settings.graphics_changed.connect(_fit_to_graphics)
	_let_flow(map, top)
	_let_shine()
	_let_fly()
	_wall_in()
	for row: Array in [["loop_p86_birds", Vector3(62, 18, -8), -7.0, 70.0], ["loop_p86_birds", Vector3(88, 18, 22), -9.0, 60.0], ["loop_p86_leaves", Vector3(80, 20, 4), -8.0, 90.0], ["loop_p86_stream", Vector3(50.8, 12, 6), -6.0, 18.0], ["loop_p86_stream", Vector3(74, 12, 14.6), -7.0, 20.0], ["loop_p86_stream", Vector3(97, 12, 15), -6.0, 18.0]]:
		var speaker := loop(row[0], row[1], row[2], row[3], _scene.day)
		speaker.play(randf() * 8.0)


func _paint_ground(map: Texture2D, top: float) -> void:
	var ground := FinaleGround.of(self).material_of("p86_garden")
	ground.set_shader_parameter(&"ground_map", map)
	ground.set_shader_parameter(&"top", top)
	ground.set_shader_parameter(&"water", top - P86Scene.TOP + float(_data.water))
	ground.set_shader_parameter(&"earth", load("res://art/textures/rome_earth/color.jpg"))
	ground.set_shader_parameter(&"pebbles", load("res://art/textures/p86_pebbles/color.jpg"))
	var dry := ground.duplicate() as ShaderMaterial
	dry.set_shader_parameter(&"water", -1000.0)
	for crag: MeshInstance3D in _scene.crags:
		crag.material_override = dry


func _plant_trees() -> void:
	for kind: String in KINDS:
		_trees[kind] = []
	for row: Array in _data.trees:
		var kind := String(row[0])
		var place := Transform3D(Basis(Vector3.UP, float(row[3])).scaled(Vector3.ONE * float(row[4])), Vector3(float(row[1]), float(row[5]) - 0.05, float(row[2])))
		_trees[kind].append(place)
		if TRUNKS.has(kind):
			stop(place.origin + Vector3.UP * 1.5, float(TRUNKS[kind]) * float(row[4]), 3.4)
	var scene := (load(TREES) as PackedScene).instantiate()
	for kind: String in KINDS:
		for piece: String in ["wood", "leaf", "farwood", "farleaf"]:
			var found := scene.find_child("%s_%s" % [kind, piece], true, false) as MeshInstance3D
			if found == null:
				continue
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = found.mesh
			many.instance_count = _trees[kind].size()
			many.visible_instance_count = 0
			many.custom_aabb = AABB(Vector3(28, 0, -55), Vector3(112, 40, 105))
			_drawn["%s_%s" % [kind, piece]] = many
			_show(many, _leaf if piece.ends_with("leaf") else _barks[0 if kind.begins_with("pine") else 1])
	scene.free()


func _show(many: MultiMesh, material: Material) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_scene.day.add_child(node)
	return node


## Chooses how each tree is drawn, the nearest first, so that they hide what is behind them.
func _choose_trees(at: Vector3) -> void:
	_looked_from = at
	for kind: String in KINDS:
		var places := _trees[kind]
		places.sort_custom(func(a: Transform3D, b: Transform3D) -> bool: return a.origin.distance_squared_to(at) < b.origin.distance_squared_to(at))
		var plain := _drawn.has(kind + "_farleaf")
		var near := places.size()
		if plain:
			near = 0
			while near < places.size() and (places[near] as Transform3D).origin.distance_to(at) < _full:
				near += 1
		for piece: String in ["wood", "leaf"]:
			_place(_drawn["%s_%s" % [kind, piece]], places, 0, near)
			if plain:
				_place(_drawn["%s_far%s" % [kind, piece]], places, near, places.size())


func _place(many: MultiMesh, places: Array, from: int, to: int) -> void:
	many.visible_instance_count = to - from
	for i: int in range(from, to):
		many.set_instance_transform(i - from, places[i])


func _sow(map: Texture2D, top: float) -> void:
	var grass := paint("grass")
	grass.set_shader_parameter(&"ground_map", map)
	grass.set_shader_parameter(&"top", top)
	for larger: float in [1.0, 1.7]:
		var flower := paint("flower")
		flower.set_shader_parameter(&"ground_map", map)
		flower.set_shader_parameter(&"top", top)
		flower.set_shader_parameter(&"heads", load(PICTURE % "flowers"))
		flower.set_shader_parameter(&"larger", larger)
		_flower_paints.append(flower)
	var meshes: Array[Mesh] = [tuft(13, 2, 0.022, 0.36), tuft(9, 1, 0.044, 0.50), flower_mesh(true), flower_mesh(false)]
	for patch: Array in _data.patches:
		var is_grass := String(patch[0]) == "grass"
		var count := int(patch[3])
		var start := int(patch[4]) * FLOATS
		for far: int in 2:
			var part_of := count if far == 0 else (count / 2 if is_grass else count * 3 / 4)
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.use_custom_data = true
			many.mesh = meshes[far + (0 if is_grass else 2)]
			many.instance_count = part_of
			many.buffer = _floats.slice(start, start + part_of * FLOATS)
			many.custom_aabb = AABB(Vector3(-7, -2, -7), Vector3(14, 4, 14))
			var node := _show(many, grass if is_grass else _flower_paints[far])
			node.position = Vector3(float(patch[1]), P86Scene.TOP, float(patch[2]))
			_sown[far].append(node)
			if far == 1:
				node.visibility_range_end = GRASS_ENDS if is_grass else FLOWERS_END
			if far == 1: # No margin between the two, or a patch first seen from there would have neither.
				node.visibility_range_end_margin = 0.6
	_floats = PackedFloat32Array()


## On Low the full plants and trees end nearer.
func _fit_to_graphics() -> void:
	var low := float(Settings.in_use().finale_detail) < 0.25
	_full = FULL_ON_LOW if low else FULL
	_looked_from = Vector3(1000, 0, 0) # So that the trees are chosen again.
	var ends := GRASS_FULL_ON_LOW if low else GRASS_FULL
	for node: MultiMeshInstance3D in _sown[0]:
		node.visibility_range_end = ends
	for node: MultiMeshInstance3D in _sown[1]:
		node.visibility_range_begin = ends


## Blades that lean out from one root.
static func tuft(blades: int, joints: int, wide: float, spread: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dice := RandomNumberGenerator.new()
	dice.seed = 860 + blades
	for blade: int in blades:
		var turn := dice.randf() * TAU
		var out := Vector3(cos(turn), 0, sin(turn))
		var root := Vector3(cos(turn * 3.7), 0, sin(turn * 3.7)) * sqrt(dice.randf()) * spread
		var side := Vector3(cos(turn + dice.randf_range(1.0, 2.2)), 0, sin(turn + 1.5)) * wide * dice.randf_range(0.75, 1.25)
		var tall := dice.randf_range(0.20, 0.50)
		var lean := dice.randf_range(0.05, 0.24)
		var tone := dice.randf()
		var at := func(j: int, k: float) -> Vector3:
			var up := float(j) / joints
			return root + out * lean * up * up + Vector3.UP * tall * (up - 0.12 * up * up) + side * k * (1.0 - pow(up, 1.6))
		for j: int in joints:
			var corners: Array[Vector2] = [Vector2(j, -1), Vector2(j, 1), Vector2(j + 1, 1), Vector2(j, -1), Vector2(j + 1, 1), Vector2(j + 1, -1)]
			for corner: Vector2 in corners.slice(0, 3 if j == joints - 1 else 6):
				tool.set_color(Color(tone, 0, 0, 1))
				tool.set_uv(Vector2(corner.y, corner.x / joints))
				tool.add_vertex(at.call(int(corner.x), corner.y) as Vector3)
	return tool.commit()


## Stem and leaves of height 1, and a head of size 1 round its root: the shader puts it on top.
static func flower_mesh(near: bool) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var point := func(at: Vector3, uv: Vector2, head: float) -> void:
		tool.set_color(Color(head, 0, 0, 1))
		tool.set_uv(uv)
		tool.add_vertex(at)
	if near:
		for side: Vector3 in [Vector3(0.007, 0, 0), Vector3(0, 0, 0.007)] as Array[Vector3]:
			point.call(-side, Vector2(0, 0), 0.0)
			point.call(side, Vector2(1, 0), 0.0)
			point.call(Vector3(0, 1, 0), Vector2(0, 1), 0.0)
		for a: float in [0.4, 2.4, 4.6] as Array[float]:
			var out := Vector3(cos(a), 0, sin(a))
			var across := Vector3(-out.z, 0, out.x) * 0.018
			point.call(Vector3(0, 0.03, 0), Vector2(0, 0.1), 0.0)
			point.call(out * 0.07 + across + Vector3.UP * 0.28, Vector2(0, 0.4), 0.0)
			point.call(out * 0.13 + Vector3.UP * 0.42, Vector2(0, 0.7), 0.0)
	var tips: Array[Basis] = [Basis(Vector3.RIGHT, 0.5)]
	if near:
		tips.append(Basis(Vector3.UP, 2.2) * Basis(Vector3.RIGHT, 0.75))
	for i: int in tips.size():
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)] as Array[Vector2]:
			point.call(tips[i] * Vector3(corner.x - 0.5, 0.0, corner.y - 0.5) + Vector3(0.0, -0.02 * i, 0.0), corner, 1.0)
	return tool.commit()


func _let_flow(map: Texture2D, top: float) -> void:
	for row: Array in [["lethe", lethe, 1.36], ["eunoe", eunoe, 1.2]]:
		var paint_ := row[1] as ShaderMaterial
		paint_.shader = load(FOLDER % "water") as Shader
		paint_.set_shader_parameter(&"ground_map", map)
		paint_.set_shader_parameter(&"top", top)
		var stream := part(_ribbon(line_of(row[0]), row[2]), Vector3(0, float(_data.water), 0), _scene.day)
		stream.material_override = paint_
		PurgatorioHeavens.of(self).mirror(paint_)
		stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eunoe.set_shader_parameter(&"silver", Color("#ffe2a0"))


## The middle of a stream, from its spring down.
func line_of(stream: String) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point: Array in _data[stream]:
		result.append(Vector2(point[0], point[1]))
	return result


func _ribbon(line: PackedVector2Array, half: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var went := 0.0
	for i: int in line.size():
		var way := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		went += line[i].distance_to(line[maxi(i - 1, 0)])
		for k: int in 5:
			var out := (k - 2) / 2.0
			tool.set_uv(Vector2(out, went))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(line[i].x - way.y * half * out, 0, line[i].y + way.x * half * out))
			if i > 0 and k > 0:
				var here := i * 5 + k
				for index: int in [here - 6, here - 5, here, here - 6, here, here - 1] as Array[int]:
					tool.add_index(index)
	return tool.commit()


## "The seven flames ahead", petals on the wind, and beams of the low sun.
func _let_shine() -> void:
	var beam := QuadMesh.new()
	beam.size = Vector2(1, 1)
	beam.orientation = PlaneMesh.FACE_Y
	var beams := MultiMesh.new()
	beams.transform_format = MultiMesh.TRANSFORM_3D
	beams.mesh = beam
	var places: Array[Transform3D] = []
	var sun := P86Scene.SUN.normalized()
	var side := Vector3.UP.cross(sun).normalized()
	for row: Array in [[43, -3.5, 1.7], [46, 9.5, 1.3], [48, -7, 2.1], [52.5, 14.6, 1.6], [57, 19.8, 1.2], [60, 24, 2.2], [65, 16.4, 1.1], [69, 21.5, 1.7], [75, 19.2, 1.3], [81, 22.5, 2.0], [87, 16.5, 1.2], [92, 21, 1.6], [58, -8, 2.0], [68, -10, 2.3], [79, -10.5, 2.0], [90, -11, 2.0], [102, -11.5, 1.6], [100, 21.5, 1.5]]:
		var foot := Vector3(float(row[0]), 11.6, float(row[1]))
		places.append(Transform3D(Basis(side * float(row[2]) * 1.35, side.cross(sun), sun * 25.0), foot + sun * 12.0))
	beams.instance_count = places.size()
	for i: int in places.size():
		beams.set_instance_transform(i, places[i])
	_show(beams, paint("shaft")).extra_cull_margin = 4.0
	var petal := QuadMesh.new()
	petal.size = Vector2(0.034, 0.028)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = petal
	many.instance_count = 420
	var dice := RandomNumberGenerator.new()
	dice.seed = 30
	for i: int in many.instance_count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	many.custom_aabb = AABB(Vector3(28, 0, -55), Vector3(112, 40, 105))
	petals = paint("petals")
	petals.set_shader_parameter(&"middle", to_global(Vector3(94.6, 15.0, 3.0)))
	_show(many, petals)


## --- Birds ---

func _let_fly() -> void:
	_birds.transform_format = MultiMesh.TRANSFORM_3D
	_birds.use_custom_data = true
	_birds.mesh = mesh_of(P86Scene.CARVED % "p86_bird", "part_0")
	_birds.instance_count = FEEDING.size() + ALOFT
	_birds.custom_aabb = AABB(Vector3(28, 0, -55), Vector3(112, 40, 105))
	var dice := RandomNumberGenerator.new()
	dice.seed = 28
	for i: int in _birds.instance_count:
		var state := {"moment": dice.randf() * TAU, "turn": dice.randf() * TAU, "up": -1.0, "kind": dice.randf()}
		if i < FEEDING.size():
			var at := FEEDING[i]
			state["at"] = Vector3(at.x, height(at) + 0.02, at.y)
		else:
			state["at"] = Vector3(dice.randf_range(48, 108), dice.randf_range(17.5, 23.0), dice.randf_range(-12, 24))
			state["wide"] = dice.randf_range(5.0, 12.0)
		_bird_state.append(state)
	_show(_birds, paint("bird"))


func _move_birds(at: Vector3) -> void:
	for i: int in _bird_state.size():
		var state := _bird_state[i]
		var home: Vector3 = state.at
		var moment: float = state.moment
		var place := Transform3D.IDENTITY
		var flies := 1.0
		if state.has("wide"):
			var a := _time * 5.2 / float(state.wide) * (1.0 if i % 2 == 0 else -1.0) + moment
			var way := Vector3(-sin(a), 0.12 * cos(a * 2.0), cos(a) * 0.7) * (1.0 if i % 2 == 0 else -1.0)
			place.origin = home + Vector3(cos(a), 0.12 * sin(a * 2.0), sin(a) * 0.7) * float(state.wide)
			place.basis = Basis.looking_at(-way.normalized())
		else:
			var up: float = state.up
			if up < 0.0 and home.distance_to(at) < 4.2:
				up = _time
				state.up = up
				if i % 3 == 0:
					sound("p86_dance", home, -22.0, 1.8)
			if up >= 0.0:
				var t := _time - up - 0.08 * (i % 4)
				if t > 26.0 and home.distance_to(at) > 9.0:
					state.up = -1.0
				t = clampf(t, 0.0, 9.0)
				var way := Vector3(cos(moment), 0.75, sin(moment) * 0.8 - 0.3).normalized()
				place.origin = home + way * (t * 3.0 + t * t * 0.5)
				place.basis = Basis.looking_at(-way).scaled(Vector3.ONE * (1.0 if t < 8.5 else 0.001))
				flies = 1.0 if t > 0.0 else 0.0
			else:
				var hop := floorf(_time * 0.7 + moment)
				var pecks := maxf(sin(_time * 5.0 + moment * 7.0), 0.0) * (0.9 if int(hop) % 3 != 0 else 0.0)
				var leap := maxf(1.0 - absf(fposmod(_time * 0.7 + moment, 1.0) - 0.12) * 9.0, 0.0)
				place.origin = home + Vector3(sin(hop * 2.3), 0, cos(hop * 3.1)) * 0.22 + Vector3.UP * 0.05 * leap
				place.basis = Basis(Vector3.UP, float(state.turn) + hop * 1.9) * Basis(Vector3.RIGHT, pecks)
				flies = 0.0
		_birds.set_instance_transform(i, place.scaled_local(Vector3.ONE * 1.25))
		_birds.set_instance_custom_data(i, Color(flies, moment / TAU, state.kind, 1))


func _process(delta: float) -> void:
	if _scene == null or not _scene.day.visible or _birds.instance_count == 0:
		return
	_time += delta
	var at := _scene.eye()
	if at.distance_to(_looked_from) > 1.5:
		_choose_trees(at)
	_move_birds(at)
	if _bloom >= 0.0:
		_bloom += delta * 7.0
		_say_bloom(Vector2.INF, 1.0)
		if _bloom > 75.0:
			_bloom = -1.0
			_say_bloom(Vector2.INF, 0.0)


var _bloom_at := Vector2.ZERO


## Flowers open wide in a ring that grows from a place.
func open_flowers(at: Vector2) -> void:
	_bloom = 0.0
	_say_bloom(at, 1.0)


func _say_bloom(at: Vector2, much: float) -> void:
	if at != Vector2.INF:
		var there := to_global(Vector3(at.x, 0, at.y))
		_bloom_at = Vector2(there.x, there.z)
	for material: ShaderMaterial in _flower_paints:
		material.set_shader_parameter(&"bloom", Vector4(_bloom_at.x, _bloom_at.y, _bloom, much))


## --- What stops the player ---

func stop(at: Vector3, radius: float, tall: float) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = tall
	_solid(shape, Transform3D(Basis.IDENTITY, at))


func _solid(shape: Shape3D, place: Transform3D) -> void:
	var body := get_node_or_null(^"Solid") as StaticBody3D
	if body == null:
		body = StaticBody3D.new()
		body.name = "Solid"
		add_child(body)
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = place
	body.add_child(node)


## Nobody walks over the rim. The wall is unseen and follows the edge.
func _wall_in() -> void:
	var middle := Vector2(81.0, -3.0)
	var ring := PackedVector2Array()
	for i: int in 180:
		var way := Vector2.from_angle(TAU * i / 180.0)
		var out := 30.0
		while out < 60.0 and is_ground(middle + way * out):
			out += 0.25
		ring.append(middle + way * (out - 0.9))
	for i: int in 180:
		var a := ring[i]
		var b := ring[(i + 1) % 180]
		var foot := (a + b) / 2.0
		if foot.distance_to(Vector2(34.5, 1.8)) < 4.6:
			continue
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.3, 4.0, a.distance_to(b) + 0.2)
		_solid(shape, Transform3D(Basis(Vector3.UP, atan2(b.x - a.x, b.y - a.y)), Vector3(foot.x, height(foot) + 1.6, foot.y)))
