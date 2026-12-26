class_name D93Hall
extends Prop
## Saturn: a round cloister in the light, the garth inside it laid out as the seven spheres, great
## rings outside, and far above a ring to arrive at. D93Climb is the ladder and the climb.
##
## The cloister is 36 bays turned round the middle, put together from a few carved pieces
## (tools/finale/land/d93.py). Angles are degrees from the south, positive to the east.

const TOP := 230.0 ## The floor of the crown.
const DOME := 0.26 ## How high the lapis dome is on which the ladder stands.
const GARTH := 21.12
const CROWN_IN := 4.6
const CROWN_OUT := 14.0
const BAYS := 36
const NEAR := 12.0 ## Within which the cloister is drawn in full.
const TILT := 0.13 ## Of the great rings. The north side is up.
const AIR_DB := -34.0 ## At the edge of hearing. Higher up not even that.
const SUN := Vector3(-0.52, 0.62, -0.70) ## The way to the light.
const MODEL := "res://art/models/finale_rock/d93_%s.glb"
const STRIPS := "res://art/textures/finale_d93/strips.png"
const BANDS := preload("res://game/props/finale/paradiso/d93_bands.gdshader")
const CLOISTER := preload("res://game/props/finale/paradiso/d93_cloister.gdshader")
const METAL := preload("res://game/props/finale/paradiso/d93_metal.gdshader")
const MONK := preload("res://game/props/finale/paradiso/d93_monk.gdshader")
const FLOCK := preload("res://game/props/finale/paradiso/d93_flock.gdshader")
const DOOR := preload("res://game/props/finale/paradiso/d93_door.gdshader")
const FIGURES: Array[String] = ["silent", "reader", "crossed", "hermit", "prayer", "still", "lifted", "crossed"]
enum {MOON, MERCURY, VENUS, SOL, MARS, JUPITER, SATURN, JACKDAWS, SCALE, TILES, HEAVEN, LACE}

## The great rings: from (out, up) to (out, up), and the friezes on each with their share of the width.
const RINGS: Array[Array] = [
	[Vector2(33, -7.5), Vector2(42, -5.0), [[SCALE, 1.0], [SATURN, 2.6], [LACE, 0.8]]],
	[Vector2(44, -4.4), Vector2(58, -0.5), [[LACE, 1.0], [JACKDAWS, 3.0], [SCALE, 1.0], [VENUS, 2.0]]],
	[Vector2(61, 0.6), Vector2(64, 1.6), [[SATURN, 1.0]]],
	[Vector2(67, 2.4), Vector2(90, 10.5), [[SCALE, 1.0], [SUN_, 3.0], [SATURN, 1.6], [LACE, 0.8], [MERCURY, 1.6]]],
	[Vector2(99, 13.5), Vector2(105, 16.0), [[SATURN, 1.0], [LACE, 0.6]]],
	[Vector2(109, 17.5), Vector2(142, 31.5), [[LACE, 0.8], [SATURN, 1.8], [JACKDAWS, 3.6], [SCALE, 1.4], [SATURN, 1.8]]],
	[Vector2(147, 33.5), Vector2(152, 36.0), [[SCALE, 1.0]]],
	[Vector2(158, 39.0), Vector2(202, 62.0), [[SATURN, 1.5], [VENUS, 3.0], [SATURN, 1.5], [SCALE, 1.5], [LACE, 1.0], [SATURN, 1.5]]],
	[Vector2(216, 70.0), Vector2(226, 76.0), [[SATURN, 1.0], [SATURN, 1.0]]],
	[Vector2(236, 82.0), Vector2(300, 122.0), [[LACE, 1.0], [SATURN, 1.3], [SUN_, 3.0], [SATURN, 1.3], [SCALE, 1.3], [SATURN, 1.3], [SATURN, 1.3]]],
]
const SUN_ := SOL

var strips: TextureLayered
var sun: DirectionalLight3D
var sky: ShaderMaterial
var flocks: Array[ShaderMaterial] = []

var _ground: FinaleGround
var _fog := 0.0
var _gates_pale := false
var _seen_from := -1000.0
var _loops: Array[AudioStreamPlayer] = []
var _pearls: FinaleSouls
var _air: AudioStreamPlayer3D
var _great := 0 # Which pearl is the largest.
var _great_at: Vector3
var _great_home: Vector3


static func of(node: Node) -> D93Hall:
	return node.get_tree().get_first_node_in_group(&"d93_hall") as D93Hall


static func on(degrees: float, out: float, up := 0.0) -> Vector3:
	var a := deg_to_rad(degrees)
	return Vector3(sin(a) * out, up, cos(a) * out)


static func model(id: String) -> Mesh:
	var scene := (load(MODEL % id) as PackedScene).instantiate()
	var mesh := (scene.get_node(^"part_0") as MeshInstance3D).mesh
	scene.free()
	return mesh


func metal(leaf := 1.0, stone := Color("#eadcc0"), worn := 0.5) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = METAL
	made.set_shader_parameter(&"leaf", leaf)
	made.set_shader_parameter(&"stone", stone)
	made.set_shader_parameter(&"worn", worn)
	return made


func _ready() -> void:
	add_to_group(&"d93_hall")
	process_priority = 100 # After Ambience, which sets its volumes every frame.
	strips = load(STRIPS) as TextureLayered
	_ground = FinaleGround.of(self)
	_light()
	_build_garth()
	_build_cloister()
	_build_figures()
	_build_rings()
	_build_crown()
	_build_flocks()
	add_child(FinaleMotes.new())
	_hush()
	_air = loop("loop_d93_air", Vector3(0, 3, 0), AIR_DB, 90.0)
	_air.play()


## The height of whoever looks, over the floor of the garth.
func eye_height() -> float:
	var eye := get_viewport().get_camera_3d()
	return to_local(eye.global_position).y if eye != null else 0.0


func _process(delta: float) -> void:
	for speaker: AudioStreamPlayer in _loops: # It is silent here, even the vents.
		speaker.volume_linear = 0.0
	if not _gates_pale:
		_pale_gates()
	var up := eye_height()
	if absf(up - _seen_from) > 0.05: # A sky that changes is drawn anew for what mirrors it.
		_seen_from = up
		sky.set_shader_parameter(&"opened", smoothstep(TOP * 0.62, TOP - 6.0, up))
		sky.set_shader_parameter(&"risen", smoothstep(10.0, TOP * 0.6, up))
	_air.volume_db = AIR_DB - 40.0 * smoothstep(2.0, 45.0, up)
	if _ground.air != null:
		_ground.air.fog_density = _fog * lerpf(1.0, 0.42, smoothstep(6.0, 120.0, up))
	_come_forward(delta)


## The gates are in the gold of this place, with its own lapis in them.
func _pale_gates() -> void:
	var gates := get_tree().get_nodes_in_group(&"finale_gates")
	_gates_pale = gates.size() >= 2 # The props of a level come one after another.
	if not _gates_pale:
		return
	var gilt := metal(1.0, Color("#eadcc0"), 0.25)
	gilt.set_shader_parameter(&"by_alpha", true)
	var door := ShaderMaterial.new()
	door.shader = DOOR
	for gate: Node in gates:
		for node: Node in gate.find_children("*", "MeshInstance3D", true, false):
			var shown := node as MeshInstance3D
			var paint := shown.material_override as ShaderMaterial
			if paint != null and paint.shader == FinaleGate.GILT:
				shown.material_override = gilt
			elif paint != null and paint.shader == FinaleGate.DARK:
				shown.material_override = door


## The air of the building runs on every floor. Not here.
func _hush() -> void:
	var ambience := FloorManager.containing(self).get_parent().get_node_or_null(^"Ambience")
	if ambience != null:
		for node: Node in ambience.get_children():
			if node is AudioStreamPlayer:
				_loops.append(node as AudioStreamPlayer)


func _light() -> void:
	sun = DirectionalLight3D.new()
	sun.light_color = Color("#ffe9bf")
	sun.light_energy = 2.4
	sun.light_bake_mode = Light3D.BAKE_DISABLED
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 78.0
	sun.directional_shadow_split_1 = 0.22
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_fade_start = 0.9
	sun.shadow_bias = 0.09
	sun.shadow_normal_bias = 2.2
	sun.shadow_blur = 0.2 # A wide edge breaks up into dots on the piers.
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(sun)
	sun.look_at_from_position(SUN.normalized() * 50.0, Vector3.ZERO)
	if _ground.air != null and _ground.air.sky != null:
		sky = _ground.air.sky.sky_material as ShaderMaterial
		_ground.air.sky.process_mode = Sky.PROCESS_MODE_REALTIME # Nothing is lit by it.
		_ground.air.sky.radiance_size = Sky.RADIANCE_SIZE_256
		_ground.air.ambient_light_energy = 0.35
		_ground.air.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
		_ground.air.adjustment_enabled = true # Rich in all this light.
		_ground.air.adjustment_saturation = 1.14
		_ground.air.adjustment_contrast = 1.12
		_fog = _ground.air.fog_density
	else:
		sky = ShaderMaterial.new()


## Bands from a list of [frieze, share, color, leaf], filling from one radius to another. `inward`
## turns them to be read from the middle.
func bands(from: float, to: float, list: Array, inward := false) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = BANDS
	material.set_shader_parameter(&"strips", strips)
	material.set_shader_parameter(&"stone_color", load("res://art/textures/hotel_marble_white/color.jpg"))
	var places := PackedVector4Array()
	var colors := PackedColorArray()
	var whole := 0.0
	for entry: Array in list:
		whole += float(entry[1])
	var r := from
	for entry: Array in list:
		var wide := (to - from) * float(entry[1]) / whole
		var many := maxf(roundf(TAU * (r + wide * 0.5) / (4.0 * wide)), 1.0)
		places.append(Vector4(r, r + wide, int(entry[0]), many if inward == (int(entry[0]) == SATURN) else -many))
		colors.append(Color(entry[2] as Color if entry.size() > 2 else Color("#d9c49a"), float(entry[3]) if entry.size() > 3 else 1.0))
		r += wide
	places.resize(12)
	colors.resize(12)
	material.set_shader_parameter(&"count", list.size())
	material.set_shader_parameter(&"band", places)
	material.set_shader_parameter(&"ground", colors)
	return material


## A shape spun round the middle, from [out, up] points that run outward along the top.
static func spun(outline: PackedVector2Array, sides: int) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var faces := PackedInt32Array()
	for k: int in outline.size() - 1: # Each strip has points of its own, so that edges stay sharp.
		var a := outline[k]
		var b := outline[k + 1]
		var way := (b - a).normalized()
		var out := Vector2(-way.y, way.x)
		var first := points.size()
		for i: int in sides + 1:
			var turn := TAU * i / sides
			var s := sin(turn)
			var c := cos(turn)
			points.append(Vector3(s * a.x, a.y, c * a.x))
			points.append(Vector3(s * b.x, b.y, c * b.x))
			var n := Vector3(s * out.x, out.y, c * out.x)
			normals.append(n)
			normals.append(n)
		for i: int in sides:
			var q := first + i * 2
			faces.append_array(PackedInt32Array([q, q + 2, q + 1, q + 1, q + 2, q + 3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## The floor: the earth in the middle, and round it the seven spheres, each in its own metal.
func _build_garth() -> void:
	var list: Array = [
		[HEAVEN, 2.1, Color("#2345a6"), 1.0],
		[LACE, 0.45, Color("#cdb27c"), 1.0],
		[MOON, 1.9, Color("#c9cdd6"), 0.85],
		[MERCURY, 1.9, Color("#b9bf95"), 0.95],
		[VENUS, 2.1, Color("#b5806f"), 0.9],
		[SOL, 2.6, Color("#b88a3e"), 1.0],
		[MARS, 2.2, Color("#84403c"), 0.95],
		[JUPITER, 2.3, Color("#d3d6de"), 0.95],
		[SATURN, 3.2, Color("#2749ac"), 1.0],
		[LACE, 0.5, Color("#cdb27c"), 1.0],
	]
	var material := bands(0.0, GARTH, list)
	material.set_shader_parameter(&"inner_shade", 0.9)
	var outline := PackedVector2Array([Vector2(0.02, DOME), Vector2(0.8, DOME - 0.02), Vector2(1.5, DOME - 0.09), Vector2(2.05, 0.10), Vector2(2.3, 0.06), Vector2(2.75, 0.05)])
	var whole := 0.0
	for entry: Array in list:
		whole += float(entry[1])
	var r := 0.0
	for i: int in list.size():
		r += float(list[i][1]) / whole * GARTH
		if i >= 1 and i < list.size() - 1: # A rounded fillet between two spheres.
			for q: Vector2 in [Vector2(-0.075, 0.0), Vector2(-0.05, 0.024), Vector2(0.0, 0.032), Vector2(0.05, 0.024), Vector2(0.075, 0.0)]:
				outline.append(Vector2(r + q.x, 0.004 + q.y))
	outline.append(Vector2(GARTH + 0.1, 0.0))
	var floor_ := part(spun(outline, 180), Vector3.ZERO)
	floor_.material_override = material
	floor_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Under the vault.
	var walk := bands(GARTH, 26.0, [[LACE, 0.72, Color("#cdb27c"), 1.0], [JACKDAWS, 2.7, Color("#c9b48e"), 0.75], [LACE, 0.8, Color("#cdb27c"), 1.0]])
	walk.set_shader_parameter(&"worn", 0.7)
	var under := part(spun(PackedVector2Array([Vector2(GARTH, 0.0), Vector2(26.0, 0.0)]), 180), Vector3.ZERO)
	under.material_override = walk
	under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# What one stands on is smooth.
	_solid(spun(PackedVector2Array([Vector2(0.02, DOME), Vector2(0.8, DOME - 0.02), Vector2(1.5, DOME - 0.09), Vector2(2.05, 0.09), Vector2(2.75, 0.02), Vector2(3.2, 0.0), Vector2(28.4, 0.0)]), 72))
	# The underside, for whoever sees it from far below.
	var rim := part(spun(PackedVector2Array([Vector2(28.0, -0.7), Vector2(24.0, -2.6), Vector2(16.0, -4.4), Vector2(6.0, -5.6), Vector2(0.1, -6.0)]), 72), Vector3.ZERO)
	rim.material_override = metal(0.6)


func _solid(mesh: Mesh, at := Transform3D.IDENTITY) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	shape.transform = at
	add_child(shape)


## Which wall a bay has.
static func wall_of(bay: int) -> String:
	if bay == 0:
		return "doorway"
	if bay == 9 or bay == 27:
		return "cell"
	return "niche" if bay % 2 == 1 else "window"


func _build_cloister() -> void:
	var kinds := {"arcade": 0, "portal": 1, "vault": 2, "niche": 3, "window": 4, "cell": 5, "doorway": 6}
	var places: Dictionary[String, Array] = {}
	for bay: int in BAYS:
		for id: String in ["portal" if bay % 9 == 0 else "arcade", "vault", wall_of(bay)]:
			# By threes, so that what lies behind the player isn't drawn, and what is far away is drawn simpler.
			var key := "%s:%d" % [id, bay / 3]
			if not places.has(key):
				places[key] = []
			places[key].append(Transform3D(Basis(Vector3.UP, TAU * bay / BAYS), Vector3.ZERO))
	var meshes: Dictionary[String, Mesh] = {}
	var simple: Dictionary[String, Mesh] = {}
	var solids: Dictionary[String, Shape3D] = {}
	var paints: Dictionary[int, ShaderMaterial] = {}
	for key: String in places:
		var id := key.get_slice(":", 0)
		if not meshes.has(id):
			var scene := (load(MODEL % id) as PackedScene).instantiate()
			meshes[id] = (scene.get_node(^"part_0") as MeshInstance3D).mesh
			simple[id] = (scene.get_node(^"far") as MeshInstance3D).mesh
			var solid := scene.get_node_or_null(^"solid") as MeshInstance3D
			if solid != null:
				solids[id] = solid.mesh.create_trimesh_shape()
			scene.free()
		var kind: int = kinds[id]
		if not paints.has(kind):
			var paint := ShaderMaterial.new()
			paint.shader = CLOISTER
			paint.set_shader_parameter(&"strips", strips)
			paint.set_shader_parameter(&"stone_color", load("res://art/textures/hotel_marble_white/color.jpg"))
			paint.set_shader_parameter(&"stone_normal", load("res://art/textures/hotel_marble_white/normal.jpg"))
			paint.set_shader_parameter(&"kind", kind)
			paints[kind] = paint
		var full := many(meshes[id], places[key], paints[kind])
		full.visibility_range_end = NEAR
		full.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var shade := many(simple[id], places[key], paints[kind]) # The simple one is enough for its shadow.
		shade.visibility_range_end = NEAR
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		many(simple[id], places[key], paints[kind]).visibility_range_begin = NEAR
		if solids.has(id):
			for at: Transform3D in places[key]:
				var shape := CollisionShape3D.new()
				shape.shape = solids[id]
				shape.transform = at
				add_child(shape)


func many(mesh: Mesh, places: Array, material: Material) -> MultiMeshInstance3D:
	var made := MultiMesh.new()
	made.transform_format = MultiMesh.TRANSFORM_3D
	made.mesh = mesh
	made.instance_count = places.size()
	for i: int in places.size():
		made.set_instance_transform(i, places[i] as Transform3D)
	var node := MultiMeshInstance3D.new()
	node.multimesh = made
	node.material_override = material
	add_child(node)
	return node


## Contemplatives in the niches: ivory with what is left of their gilding.
func _build_figures() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = MONK
	FinaleFigures.carve(paint)
	paint.set_shader_parameter(&"marks", 0.45)
	paint.set_shader_parameter(&"pits", 0.3)
	paint.set_shader_parameter(&"grime", 0.45)
	paint.set_shader_parameter(&"dust", Color(0.5, 0.48, 0.44, 0.0))
	var places: Dictionary[String, Array] = {}
	var next := 0
	for bay: int in BAYS:
		if wall_of(bay) != "niche":
			continue
		var id := FIGURES[next % FIGURES.size()]
		next += 1
		if not places.has(id):
			places[id] = []
		var size := 1.12 if id in ["reader", "still", "prayer"] else 0.98
		var a := bay * 10.0
		places[id].append(Transform3D(Basis(Vector3.UP, deg_to_rad(a + 180.0)).scaled(Vector3(0.94, 1.0, 0.8) * size), on(a, 25.52 if id != "prayer" else 25.45, 0.605)))
	for id: String in places:
		many(FinaleFigures.mesh("d93_" + id), places[id], paint).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # They stand in the shade.


func _build_rings() -> void:
	var held := pivot(Vector3.ZERO)
	held.rotation.x = TILT
	for i: int in RINGS.size():
		var from: Vector2 = RINGS[i][0]
		var to: Vector2 = RINGS[i][1]
		var list: Array = []
		for entry: Array in RINGS[i][2]:
			# Lapis under the smallest carvings, so that their order can be seen from afar.
			var dark: bool = entry[0] in [SATURN, JACKDAWS, SCALE]
			list.append([entry[0], entry[1], Color("#2b50b4") if dark else Color("#dcc594"), 1.0])
		var material := bands(from.x, to.x, list, true)
		material.set_shader_parameter(&"relief", 1.3)
		material.set_shader_parameter(&"grooves", 60.0 / (to.x - from.x) * 1.0)
		material.set_shader_parameter(&"leaf_size", 0.5 + i * 0.25)
		material.set_shader_parameter(&"worn", 0.25)
		material.set_shader_parameter(&"glow", 0.05 + 0.012 * i)
		material.set_shader_parameter(&"spin", 0.0021 / (1.0 + i * 0.6) * (1.0 if i % 2 == 0 else -1.0))
		var way := (to - from).normalized()
		var up := Vector2(-way.y, way.x)
		var thick := 0.25 + from.x * 0.004
		var lip := thick * 0.9
		var ring := part(spun(PackedVector2Array([from - up * thick, from + up * lip * 0.5, from + up * lip + way * lip * 0.4, from + up * lip + way * lip, from + way * lip * 1.4,
				from.lerp(to, 0.5) - up * from.distance_to(to) * 0.02, to - way * lip * 1.4, to + up * lip - way * lip, to + up * lip - way * lip * 0.4, to + up * lip * 0.5, to - up * thick, from - up * thick]), 216), Vector3.ZERO, held)
		ring.material_override = material
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_crown() -> void:
	var held := pivot(Vector3(0, TOP, 0))
	var list: Array = [
		[LACE, 0.7, Color("#e2cf9f"), 1.0],
		[SCALE, 1.5, Color("#2345a6"), 1.0],
		[SOL, 3.0, Color("#d2b983"), 1.0],
		[HEAVEN, 1.9, Color("#2345a6"), 1.0],
		[MERCURY, 1.3, Color("#ece0c0"), 1.0],
		[LACE, 0.6, Color("#e2cf9f"), 1.0],
	]
	var material := bands(CROWN_IN, CROWN_OUT, list)
	material.set_shader_parameter(&"glow", 0.18)
	var top := part(spun(PackedVector2Array([Vector2(CROWN_IN + 0.1, 0.0), Vector2(CROWN_OUT, 0.0)]), 144), Vector3.ZERO, held)
	top.material_override = material
	var under := part(spun(PackedVector2Array([Vector2(CROWN_OUT, -0.35), Vector2(12.4, -0.95), Vector2(9.0, -1.15), Vector2(6.2, -0.95), Vector2(CROWN_IN, -0.5)]), 144), Vector3.ZERO, held)
	under.material_override = bands(CROWN_IN, CROWN_OUT, [[LACE, 0.7], [SATURN, 2.0, Color("#2b50b4")], [SOL, 3.4], [SATURN, 2.0, Color("#2b50b4")], [LACE, 0.7]])
	(under.material_override as ShaderMaterial).set_shader_parameter(&"glow", 0.12)
	_solid(spun(PackedVector2Array([Vector2(CROWN_IN, 0.0), Vector2(CROWN_OUT + 0.2, 0.0)]), 72), held.transform)
	var ivory := metal(0.55, Color("#f3e8d0"), 0.4)
	var places: Array = []
	for i: int in 24:
		places.append(Transform3D(Basis(Vector3.UP, TAU * i / 24), held.position))
	var edge := metal(0.75, Color("#f3e8d0"), 0.4)
	edge.set_shader_parameter(&"strips", strips)
	edge.set_shader_parameter(&"round_frieze", Vector3(CROWN_IN - 0.03, CROWN_IN + 0.39, float(LACE)))
	many(model("coping"), places, edge)
	places = []
	for i: int in BAYS:
		places.append(Transform3D(Basis(Vector3.UP, TAU * i / BAYS), held.position))
	many(model("rail"), places, ivory)
	for i: int in 36: # Nobody goes over the edge, not even with a leap.
		var a := i * 10.0
		_wall(Vector3(2.6, 4.0, 0.4), held.position + on(a, CROWN_OUT + 0.05, 2.0), a)
	for i: int in 18:
		_wall(Vector3(1.75, 0.5, 0.34), held.position + on(i * 20.0, CROWN_IN + 0.17, 0.2), i * 20.0)
	# What the gate stands in.
	var halo := part(model("halo"), Vector3(0, 0, -11.9), held)
	var gilt := metal(1.0, Color("#eadcc0"), 0.35)
	gilt.set_shader_parameter(&"strips", strips)
	gilt.set_shader_parameter(&"halo", true)
	halo.material_override = gilt
	# The hundred pearls, and the largest of them, who comes forward.
	var lights: Array[Vector3] = []
	for i: int in 100:
		var a := (i + 0.5) * 3.6
		lights.append(held.position + on(a, CROWN_OUT - 0.02 + 0.25 * sin(i * 2.4), 2.05 + 0.34 * sin(i * 1.7)))
	_great = 36
	_great_home = held.position + on(130.0, CROWN_OUT - 1.4, 2.3)
	lights[_great] = _great_home
	_great_at = _great_home
	_pearls = FinaleSouls.crowd(lights, Color("#ffedc4"), 0.85)
	_pearls.put(_great, _great_home, 2.3)
	_pearls.value(&"drift", 0.05)
	_pearls.value(&"ring", 0.55)
	_pearls.value(&"least", 0.0025)
	_pearls.roam(held.position, 18.0)
	add_child(_pearls)


func _wall(size: Vector3, at: Vector3, degrees: float) -> void:
	var shape := CollisionShape3D.new()
	var block := BoxShape3D.new()
	block.size = size
	shape.shape = block
	shape.position = at
	shape.rotation.y = deg_to_rad(degrees)
	add_child(shape)


## The largest of the pearls comes to whoever stands in the crown, and goes home when they leave.
func _come_forward(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or _pearls == null:
		return
	var at := to_local(player.global_position)
	var goal := _great_home
	if at.y > TOP - 3.0:
		var eyes := at + Vector3.UP * 1.75
		var away := _great_home - eyes
		away.y = 0.0
		if away.length() < 9.0:
			goal = eyes + away.normalized() * minf(away.length(), 2.1)
	if goal.distance_to(_great_at) < 0.002:
		return
	_great_at = _great_at.lerp(goal, 1.0 - exp(-0.9 * delta))
	_pearls.put(_great, _great_at, 2.3)


## How near the largest pearl has come. For the test.
func great_pearl() -> Vector3:
	return _great_at


func _build_flocks() -> void:
	# Those that come down the ladder and wheel off, like jackdaws at daybreak.
	flock(1100, 0, Vector2(0.08, 0.19), 1.0)
	# And those that go round on the great rings, in their order.
	var places: Array[Color] = []
	var held := Basis(Vector3.RIGHT, TILT)
	for i: int in RINGS.size():
		var from: Vector2 = RINGS[i][0]
		var to: Vector2 = RINGS[i][1]
		for row: float in ([0.0, 1.0] if to.x - from.x < 12.0 else [0.0, 0.5, 1.0]):
			var at := from.lerp(to, row)
			var count := int(TAU * at.x / (3.6 + at.x * 0.045))
			for k: int in count:
				places.append(Color(float(k) / count, at.x, at.y + 0.9 + at.x * 0.006, 0.0021 / (1.0 + i * 0.6) * (1.0 if i % 2 == 0 else -1.0)))
	var choirs := flock(places.size(), 1, Vector2(0.40, 0.55), 1.0, places)
	(choirs.material_override as ShaderMaterial).set_shader_parameter(&"least", 0.0062)
	choirs.basis = held
	# Round the crown they stand in tiers, as in a theater whose far side can't be seen.
	places.clear()
	for tier: int in 15:
		var up := deg_to_rad(3.0 + tier * 3.1)
		var count := int(210 * cos(up))
		for k: int in count:
			places.append(Color((k + 0.5 * (tier % 2)) / count, cos(up) * 150.0, TOP + sin(up) * 150.0, 0.0028 * (1.0 if tier % 2 == 0 else -1.0)))
	flock(places.size(), 1, Vector2(1.9, 2.5), 1.0, places)


## Lights that fly by themselves, all in the shader. `mode` is what they do there.
func flock(count: int, mode: int, size: Vector2, energy: float, places: Array[Color] = []) -> MultiMeshInstance3D:
	var dice := RandomNumberGenerator.new()
	dice.seed = 93 + mode
	var paint := ShaderMaterial.new()
	paint.shader = FLOCK
	paint.set_shader_parameter(&"mode", mode)
	paint.set_shader_parameter(&"energy", energy)
	paint.set_shader_parameter(&"size", size)
	flocks.append(paint)
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var made := MultiMesh.new()
	made.transform_format = MultiMesh.TRANSFORM_3D
	made.use_custom_data = true
	made.mesh = quad
	made.instance_count = count
	for i: int in count:
		made.set_instance_transform(i, Transform3D.IDENTITY)
		made.set_instance_custom_data(i, places[i] if not places.is_empty() else Color(dice.randf(), dice.randf(), dice.randf(), dice.randi_range(0, 11)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = made
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-320, -30, -320), Vector3(640, 420, 640))
	add_child(node)
	return node
