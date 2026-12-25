class_name MoonGround
extends Prop
## The Moon outside: land to the horizon, rocks, and something solid to stand on.
## tools/moon/terrain.py makes the land. It must stay the first prop on the floor.
##
## `MoonGround.height(at)` is how high the ground is under a point in the world.

const NEAR := 1025
const CELL := 0.6
const FAR := 513
const FAR_CELL := 24.0
const HALF := 307.2
const TILE := 64 # Cells along a side of one tile.
const TILES := 16
const STEPS: Array[int] = [1, 2, 4, 8, 16] # Coarser with distance.
const REACHES: Array[float] = [34.0, 70.0, 130.0, 230.0]
const ART := "res://art/textures/moon/"
const DATA := "res://data/moon/"
const ROCK_BLOCKS := 0.45 # Smaller rocks are stepped over.

static var _heights := PackedFloat32Array()
static var _far := PackedFloat32Array()
static var _here: MoonGround
static var _places: Dictionary = {}

var _tiles: Array[MeshInstance3D] = []
var _middles: Array[Vector2] = []
var _meshes: Array[Mesh] = []
var _rim: Mesh
var _rocks: Array[Mesh] = []
var _list: Dictionary = {}
var _shape: HeightMapShape3D
var _look := 0.0


## Runs on the reading thread, where taking long holds nothing up.
func prepare() -> void:
	_read_land()
	_list = Building.read_json(DATA + "rocks.json")
	_shape = HeightMapShape3D.new()
	_shape.map_width = NEAR
	_shape.map_depth = NEAR
	var scaled := PackedFloat32Array(_heights) # The shape's cells are a meter wide, so the whole is scaled.
	for i: int in scaled.size():
		scaled[i] /= CELL
	_shape.map_data = scaled
	for step: int in STEPS:
		_meshes.append(_tile(step))
	_rim = _far_land()
	for kind: int in 4:
		_rocks.append(_rock(kind))


static func _read_land() -> void:
	if _heights.is_empty():
		_heights = FileAccess.get_file_as_bytes(DATA + "near.bin").decompress(NEAR * NEAR * 4, FileAccess.COMPRESSION_DEFLATE).to_float32_array()
		_far = FileAccess.get_file_as_bytes(DATA + "far.bin").decompress(FAR * FAR * 4, FileAccess.COMPRESSION_DEFLATE).to_float32_array()


func _enter_tree() -> void:
	_here = self


func _exit_tree() -> void:
	if _here == self:
		_here = null


func _ready() -> void:
	if _meshes.is_empty():
		prepare()
	MoonBase.set_middle(global_position)
	_make_solid()
	var near := Image.create_from_data(NEAR, NEAR, false, Image.FORMAT_RF, _heights.to_byte_array())
	var far := Image.create_from_data(FAR, FAR, false, Image.FORMAT_RF, _far.to_byte_array())
	var land := _material(near, "near", NEAR * CELL, false)
	var holder := Node3D.new()
	holder.name = "Land"
	add_child(holder)
	for i: int in TILES * TILES:
		var tile := MeshInstance3D.new()
		tile.mesh = _meshes[-1]
		tile.material_override = land
		var middle := (Vector2(i % TILES, i / TILES) - Vector2.ONE * (TILES - 1) / 2.0) * TILE * CELL
		tile.position = Vector3(middle.x, 0, middle.y)
		tile.custom_aabb = _box_of(i)
		_outside(tile)
		holder.add_child(tile)
		_tiles.append(tile)
		_middles.append(middle)
	var rim := MeshInstance3D.new()
	rim.name = "Horizon"
	rim.mesh = _rim
	rim.material_override = _material(far, "far", FAR * FAR_CELL, true)
	rim.custom_aabb = AABB(Vector3(-6200, -60, -6200), Vector3(12400, 900, 12400))
	_outside(rim)
	holder.add_child(rim)
	_scatter()
	_choose(Vector3.ZERO)


## How high the ground is at a point of the world, in the world.
static func height(at: Vector3) -> float:
	_read_land()
	var middle := MoonBase.middle
	var x := clampf((at.x - middle.x) / CELL + NEAR / 2, 0.0, NEAR - 1.001)
	var z := clampf((at.z - middle.z) / CELL + NEAR / 2, 0.0, NEAR - 1.001)
	var i := int(z) * NEAR + int(x)
	var fx := x - int(x)
	var fz := z - int(z)
	return middle.y + lerpf(lerpf(_heights[i], _heights[i + 1], fx), lerpf(_heights[i + NEAR], _heights[i + NEAR + 1], fx), fz)


## Which way the ground faces there.
static func normal(at: Vector3, reach := 0.6) -> Vector3:
	return Vector3(height(at - Vector3.RIGHT * reach) - height(at + Vector3.RIGHT * reach), 2.0 * reach,
			height(at - Vector3.BACK * reach) - height(at + Vector3.BACK * reach)).normalized()


## A named place from tools/moon/terrain.py, in the world, on the ground.
static func place(id: String) -> Vector3:
	if _places.is_empty():
		_places = Building.read_json(DATA + "rocks.json").places
	var at: Array = _places[id]
	return MoonBase.middle + Vector3(at[0], at[1], at[2])


## Large rocks near a point, as [x, z, size] from the middle, for things that drive or fly.
func rocks_near(at: Vector3, reach: float) -> Array[Vector3]:
	var found: Array[Vector3] = []
	var here := at - MoonBase.middle
	for rock: Array in _list.rocks:
		if rock[2] < ROCK_BLOCKS: # The largest come first.
			break
		if Vector2(rock[0] - here.x, rock[1] - here.z).length() < reach + rock[2]:
			found.append(Vector3(rock[0], rock[1], rock[2]))
	return found


func _outside(node: GeometryInstance3D) -> void:
	node.layers = City.OUTDOORS
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED


func _material(heights: Image, id: String, size: float, is_far: bool) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://game/props/moon/ground.gdshader")
	made.set_shader_parameter(&"heights", ImageTexture.create_from_image(heights))
	made.set_shader_parameter(&"near_map", load(ART + id + ".png"))
	made.set_shader_parameter(&"detail", load(ART + "detail.png"))
	made.set_shader_parameter(&"size", size)
	made.set_shader_parameter(&"is_far", is_far)
	made.set_shader_parameter(&"middle", global_position)
	return made


func _make_solid() -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	var shape := CollisionShape3D.new()
	shape.shape = _shape
	body.add_child(shape)
	body.scale = Vector3.ONE * CELL
	add_child(body)
	# Nobody goes past the last flags.
	var fence := StaticBody3D.new()
	fence.name = "Limit"
	for i: int in 32:
		var panel := CollisionShape3D.new()
		var slab := BoxShape3D.new()
		slab.size = Vector3(62, 400, 2)
		panel.shape = slab
		panel.transform = Transform3D(Basis(Vector3.UP, TAU * i / 32.0), Vector3(sin(TAU * i / 32.0), 0, cos(TAU * i / 32.0)) * 292.0)
		fence.add_child(panel)
	add_child(fence)


## Each tile as fine as it needs to be from where the camera is.
func _choose(eye: Vector3) -> void:
	for i: int in _tiles.size():
		var off := Vector2(absf(eye.x - _middles[i].x), absf(eye.z - _middles[i].y)) - Vector2.ONE * TILE * CELL / 2.0
		var away := maxf(off.max(Vector2.ZERO).length(), absf(eye.y) - 12.0)
		var level := 0
		while level < REACHES.size() and away > REACHES[level]:
			level += 1
		_tiles[i].mesh = _meshes[level]


func _process(delta: float) -> void:
	_look -= delta
	var camera := get_viewport().get_camera_3d()
	if _look > 0.0 or camera == null:
		return
	_look = 0.25
	_choose(camera.global_position - global_position)


func _box_of(i: int) -> AABB:
	var low := INF
	var high := -INF
	var x0 := (i % TILES) * TILE
	var z0 := (i / TILES) * TILE
	for z: int in range(z0, z0 + TILE + 1, 4):
		for x: int in range(x0, x0 + TILE + 1, 4):
			var h := _heights[z * NEAR + x]
			low = minf(low, h)
			high = maxf(high, h)
	var half := TILE * CELL / 2.0
	return AABB(Vector3(-half, low - 1.5, -half), Vector3(half * 2, high - low + 3.0, half * 2))


## A flat square whose skirts are lower. The shader gives it its heights.
static func _tile(step: int) -> Mesh:
	var side := TILE / step + 1
	var half := TILE * CELL / 2.0
	var points := PackedVector3Array()
	var order := PackedInt32Array()
	for z: int in side:
		for x: int in side:
			points.append(Vector3(x * step * CELL - half, 0, z * step * CELL - half))
	for z: int in side - 1:
		for x: int in side - 1:
			var i := z * side + x
			order.append_array([i, i + 1, i + side, i + 1, i + side + 1, i + side])
	var edges: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	for k: int in side:
		edges[0].append(side - 1 - k)
		edges[1].append(k * side)
		edges[2].append((side - 1) * side + k)
		edges[3].append((side - k) * side - 1)
	for edge: PackedInt32Array in edges:
		for k: int in side - 1:
			var first := points.size()
			points.append(points[edge[k]] + Vector3.DOWN * step * 0.45)
			points.append(points[edge[k + 1]] + Vector3.DOWN * step * 0.45)
			order.append_array([edge[k], edge[k + 1], first, edge[k + 1], first + 1, first])
	return _mesh(points, order)


static func _far_land() -> Mesh:
	var points := PackedVector3Array()
	var order := PackedInt32Array()
	var rings := 46
	var spokes := 192
	for r: int in rings:
		var away := 285.0 * pow(5900.0 / 285.0, r / float(rings - 1))
		for s: int in spokes:
			points.append(Vector3(sin(TAU * s / spokes), 0, cos(TAU * s / spokes)) * away)
	for r: int in rings - 1:
		for s: int in spokes:
			var a := r * spokes + s
			var c := r * spokes + (s + 1) % spokes
			order.append_array([a, c, a + spokes, c, c + spokes, a + spokes])
	return _mesh(points, order)


static func _mesh(points: PackedVector3Array, order: PackedInt32Array) -> Mesh:
	var normals := PackedVector3Array()
	normals.resize(points.size())
	normals.fill(Vector3.UP)
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_NORMAL] = normals
	surface[Mesh.ARRAY_INDEX] = order
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	return made


## A lump a meter across with its corners knocked off.
static func _rock(kind: int) -> Mesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 40 + kind
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 11
	ball.rings = 6
	var source := ball.get_mesh_arrays()
	var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var cuts: Array[Plane] = []
	for i: int in 11:
		cuts.append(Plane(Vector3(dice.randfn(), dice.randfn() * 0.8, dice.randfn()).normalized(), dice.randf_range(0.26, 0.44)))
	var squash := Vector3(dice.randf_range(0.85, 1.15), dice.randf_range(0.6, 0.9), dice.randf_range(0.75, 1.0))
	for i: int in points.size():
		var p := points[i]
		for cut: Plane in cuts:
			var over := cut.distance_to(p)
			if over > 0.0:
				p -= cut.normal * over
		points[i] = p * squash
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for index: int in source[Mesh.ARRAY_INDEX] as PackedInt32Array:
		tool.add_vertex(points[index])
	tool.generate_normals()
	return tool.commit()


func _scatter() -> void:
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/moon/rock.gdshader")
	look.set_shader_parameter(&"near_map", load(ART + "near.png"))
	look.set_shader_parameter(&"detail", load(ART + "detail.png"))
	look.set_shader_parameter(&"middle", global_position)
	var groups: Dictionary[Vector3i, Array] = {} # By kind and by the piece of land they are on.
	var body := StaticBody3D.new()
	body.name = "Rocks"
	for rock: Array in _list.rocks:
		var size: float = rock[2]
		var at := Vector3(rock[0], 0, rock[1])
		at.y = height(global_position + at) - global_position.y
		var turn := Basis(Vector3.UP, deg_to_rad(rock[3]))
		groups.get_or_add(Vector3i(rock[4], floori(rock[0] / 100.0), floori(rock[1] / 100.0)), []).append(Transform3D(turn.scaled(Vector3.ONE * size), at + Vector3.UP * size * 0.16))
		if size >= ROCK_BLOCKS:
			var shape := CollisionShape3D.new()
			var ball := SphereShape3D.new()
			ball.radius = size * 0.4
			shape.shape = ball
			shape.position = at + Vector3.UP * size * 0.1
			body.add_child(shape)
	add_child(body)
	for key: Vector3i in groups:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = _rocks[key.x]
		many.instance_count = groups[key].size()
		for i: int in groups[key].size():
			many.set_instance_transform(i, groups[key][i])
		var shown := MultiMeshInstance3D.new()
		shown.multimesh = many
		shown.material_override = look
		_outside(shown)
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		shown.visibility_range_end = 260.0
		add_child(shown)
