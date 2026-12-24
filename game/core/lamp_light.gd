class_name LampLight extends Node
## Light from a floor's baked lamps for whatever the bake left out, without drawing the
## lamps. Loose things are a small part of the screen, but while a lamp is there for
## them, the card asks at every dot whether it applies, which is slow on small cards.
##
## Each point of a grid gets all the light that reaches it. Godot then lights a thing
## from the points around its middle, the same all over. That is fine for a cup or a
## chair. Longer things keep the lamps near them, from the length each choice of graphics
## gives as `lamps_from`. On High that is 0: the lamps stay as they are. With --lamps they
## do on every choice, to compare: scripts/bench --graphics=low --lamps.

const STEP := Vector3(1.4, 1.2, 1.4) ## Between the grid's points, at most, in meters.
const POINTS := 20000 ## At most. A floor with a long tunnel gets a wider grid.
const THIN := 1.0 ## Narrower things never count as long: nobody sees that a rope is lit evenly.
const OUTSIDE := 60.0 ## Nor do longer ones, which are painted views larger than the tower.
const NEAREST := 0.5 # A lamp is no brighter than at this distance.
const CAMERAS := (1 << RoomReflections.FIRST_BIT) - 1
const LIVE_LAYER := 1 << 14 ## Things on this render layer still get the lamps near them.
## These floors switch or replace their baked lamps while the player is there.
const SWITCHED: Array[String] = ["yellow", "basement_plant", "basement_deep"]
const SETTLE_TIME := 0.25 # Between looks at whether anything big has moved.
## The six ways from one corner of a cell to the far one, which cut it into tetrahedra.
const WAYS: Array[Vector3i] = [Vector3i(0, 1, 2), Vector3i(0, 2, 1), Vector3i(2, 0, 1), Vector3i(1, 0, 2), Vector3i(1, 2, 0), Vector3i(2, 1, 0)]
const NOWHERE := -2147483648

static var _unshaded := RegEx.create_from_string("render_mode[^;]*\\bunshaded\\b")

var _lightmap: LightmapGI
var _lamps: Array[Light3D] = []
var _layers: Dictionary[Light3D, int] = {} # What each lamp was on.
var _copies: Dictionary[Light3D, Light3D] = {} # Of lamps near something long, which only it gets.
var _baked: Dictionary[Node, bool] = {}
var _big: Dictionary[GeometryInstance3D, Vector3] = {} # And where each was.
var _new: Array[Node] = []
var _wait := 0.0
var _long: float = Settings.in_use().lamps_from
var _was: Dictionary # What the bake made.


static func wanted(floor_id: String) -> bool:
	return Settings.in_use().lamps_from > 0.0 and not Args.has("lamps") and floor_id not in SWITCHED


static func lamps_of(root: Node3D) -> Array[Light3D]:
	var lamps: Array[Light3D] = []
	for node: Node in root.get_node(^"Generated/Lights").get_children() if root.has_node(^"Generated/Lights") else []:
		var lamp := node as Light3D
		if lamp != null and lamp.light_bake_mode == Light3D.BAKE_STATIC:
			lamps.append(lamp)
	return lamps


## Takes the lamps of a floor away. `found` is from grid(). The lightmap may be put in the
## tree before or after. Call take_in() for what is there already.
static func start(root: Node3D, lightmap: LightmapGI, found: Dictionary) -> LampLight:
	var made := LampLight.new()
	made.name = "LampLight"
	made._lightmap = lightmap
	made._lamps = lamps_of(root)
	made._was = lightmap.light_data.get(&"probe_data")
	made._use(found)
	root.add_child(made)
	return made


## Gives the lamps back.
func stop() -> void:
	# First, while the long things are still on their layer. Godot crashes if a light
	# leaves after what it was lighting has gone off the layers it lights.
	for lamp: Light3D in _copies:
		remove_child(_copies[lamp])
		_copies[lamp].free()
	for lamp: Light3D in _layers:
		lamp.layers = _layers[lamp]
	for thing: Variant in _big:
		if is_instance_valid(thing):
			(thing as GeometryInstance3D).layers &= ~LIVE_LAYER
			(thing as GeometryInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_use(_was)
	get_parent().remove_child(self) # Now, before another one starts.
	queue_free()


func _use(found: Dictionary) -> void:
	var data := _lightmap.light_data
	_lightmap.light_data = null # Godot looks at the grid only as the light comes in.
	data.set(&"probe_data", found)
	_lightmap.light_data = data


func _ready() -> void:
	var data := _lightmap.light_data
	for i: int in data.get_user_count():
		_baked[_lightmap.get_node_or_null(data.get_user_path(i))] = true
	get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	if _lightmap.light_data != null: # The next visit may get the same light, on High.
		_lightmap.light_data.set(&"probe_data", _was)


func _on_node_added(node: Node) -> void:
	if node is GeometryInstance3D:
		_new.append(node)


func _process(delta: float) -> void:
	for node: Variant in _new: # A frame later, when whoever made them has set them up.
		if is_instance_valid(node) and (node as Node).is_inside_tree():
			take_in(node as GeometryInstance3D)
	_new.clear()
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = SETTLE_TIME
	for thing: Variant in _big.keys():
		if not is_instance_valid(thing):
			_big.erase(thing)
		elif (thing as Node3D).is_inside_tree() and not (thing as Node3D).global_position.is_equal_approx(_big[thing]):
			_add_big(thing as GeometryInstance3D)


## Has something lit by the grid, or by the lamps near it if it is big.
func take_in(thing: GeometryInstance3D) -> void:
	if _baked.has(thing) or thing.layers & City.OUTDOORS or thing is Label3D:
		return
	var size := (thing.global_transform * thing.get_aabb()).size
	var longest := size[size.max_axis_index()]
	var across := size.x + size.y + size.z - longest - size[size.min_axis_index()]
	if thing.layers & 1 and longest > _long and longest < OUTSIDE and across > THIN and not thing is GPUParticles3D \
			and not String(thing.name).ends_with("Frame") and _is_shaded(thing): # Bars around a window.
		thing.layers |= LIVE_LAYER
		thing.gi_mode = GeometryInstance3D.GI_MODE_DISABLED # Or it would get both.
		_add_big(thing)
	elif thing.gi_mode == GeometryInstance3D.GI_MODE_STATIC:
		thing.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC


## Call after take_in() has had everything.
##
## Godot draws reflections without the baked light, so they need the lamps. They alone
## see the layers above a camera's 20, where RoomReflections puts each storey.
func take_lamps() -> void:
	for lamp: Light3D in _lamps:
		_layers[lamp] = lamp.layers
		lamp.layers &= ~CAMERAS
	for thing: GeometryInstance3D in _big:
		_add_big(thing)


func _add_big(thing: GeometryInstance3D) -> void:
	_big[thing] = thing.global_position
	var box := thing.global_transform * thing.get_aabb()
	for lamp: Light3D in _layers:
		var at := lamp.global_position
		if not _copies.has(lamp) and at.distance_to(at.clamp(box.position, box.end)) < lamp.get_param(Light3D.PARAM_RANGE):
			var copy := lamp.duplicate(0) as Light3D
			for child: Node in copy.get_children(): # Its panel.
				copy.remove_child(child)
				child.free()
			copy.layers = 1
			copy.light_cull_mask = LIVE_LAYER
			add_child(copy)
			copy.global_transform = lamp.global_transform
			_copies[lamp] = copy


static func _is_shaded(thing: GeometryInstance3D) -> bool:
	var materials: Array[Material] = [thing.material_override]
	var mesh: Mesh = null
	if thing is MeshInstance3D:
		mesh = (thing as MeshInstance3D).mesh
	elif thing is MultiMeshInstance3D and (thing as MultiMeshInstance3D).multimesh != null:
		mesh = (thing as MultiMeshInstance3D).multimesh.mesh
	if thing.material_override == null and mesh != null:
		materials.clear()
		for i: int in mesh.get_surface_count():
			var own: Material = (thing as MeshInstance3D).get_surface_override_material(i) if thing is MeshInstance3D else null
			materials.append(own if own != null else mesh.surface_get_material(i))
	return materials.any(func(material: Material) -> bool:
		var painted := material as ShaderMaterial
		if painted != null and painted.shader != null:
			return _unshaded.search(painted.shader.code) == null
		var plain := material as BaseMaterial3D
		return plain == null or plain.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED)


## Works out the grid, as Godot wants it for `probe_data`: what the bake `was` there, which
## is light from the walls and the sky, with the lamps added. Safe on any thread.
static func grid(lamps: Array[Light3D], was: Dictionary) -> Dictionary:
	var bounds: AABB = was.bounds
	var wider := maxf(pow(bounds.get_volume() / (STEP.x * STEP.y * STEP.z) / POINTS, 1.0 / 3.0), 1.0)
	var cells := Vector3i((bounds.size / STEP / wider).ceil())
	var step := bounds.size / Vector3(cells)
	var count := cells + Vector3i.ONE
	var points := PackedVector3Array()
	for z: int in count.z:
		for y: int in count.y:
			for x: int in count.x:
				points.append(bounds.position + Vector3(x, y, z) * step)
	var light := PackedColorArray()
	light.resize(points.size() * 9)
	light.fill(Color(0, 0, 0, 1))
	_copy(was, points, light)
	for lamp: Light3D in lamps:
		_shine(lamp, light, bounds.position, step, count)
	return {"bounds": bounds, "interior": false, "baked_exposure": 1.0, "points": points,
			"sh": light, "tetrahedra": _tetrahedra(cells, count), "bsp": _tree(cells, bounds.position, step)}


## The light the bake left at some points. Its own points are few and far apart.
static func _copy(was: Dictionary, points: PackedVector3Array, light: PackedColorArray) -> void:
	var tree := (was.bsp as PackedInt32Array).to_byte_array()
	if tree.is_empty():
		return
	var old: PackedVector3Array = was.points
	var old_light: PackedColorArray = was.sh
	var corners: PackedInt32Array = was.tetrahedra
	var shares: Dictionary[int, Basis] = {}
	for i: int in points.size():
		var at := points[i]
		var node := 0
		while node >= 0:
			var place := node * 24
			var side := tree.decode_float(place) * at.x + tree.decode_float(place + 4) * at.y + tree.decode_float(place + 8) * at.z
			node = tree.decode_s32(place + (16 if side > tree.decode_float(place + 12) else 20))
		if node == NOWHERE:
			continue
		var first := (-1 - node) * 4
		var corner := old[corners[first]]
		if not shares.has(first):
			shares[first] = Basis(old[corners[first + 1]] - corner, old[corners[first + 2]] - corner, old[corners[first + 3]] - corner).inverse()
		var share := shares[first] * (at - corner)
		var each: PackedFloat32Array = [1.0 - share.x - share.y - share.z, share.x, share.y, share.z]
		for k: int in 4:
			var part := clampf(each[k], 0.0, 1.0)
			var from := corners[first + k] * 9
			for m: int in 9 if part > 0.001 else 0:
				light[i * 9 + m] += old_light[from + m] * part


## Adds one lamp, dimming with distance as Godot's shader does it.
static func _shine(lamp: Light3D, light: PackedColorArray, corner: Vector3, step: Vector3, count: Vector3i) -> void:
	var spot := lamp as SpotLight3D
	var reach := lamp.get_param(Light3D.PARAM_RANGE)
	var fading := lamp.get_param(Light3D.PARAM_ATTENUATION)
	var edge := cos(deg_to_rad(spot.spot_angle)) if spot != null else 0.0
	var power := lamp.light_color.srgb_to_linear() * lamp.light_energy
	var at := lamp.position
	var way := -lamp.basis.z.normalized()
	var from := Vector3i(((at - Vector3.ONE * reach - corner) / step).ceil()).max(Vector3i.ZERO)
	var to := Vector3i(((at + Vector3.ONE * reach - corner) / step).floor()).min(count - Vector3i.ONE)
	for z: int in range(from.z, to.z + 1):
		for y: int in range(from.y, to.y + 1):
			for x: int in range(from.x, to.x + 1):
				var toward := at - corner - Vector3(x, y, z) * step
				var far := toward.length()
				if far >= reach:
					continue
				var d := toward / maxf(far, 0.001)
				var left := 1.0 - pow(far / reach, 4.0)
				var strength := left * left * pow(maxf(far, NEAREST), -fading)
				if spot != null:
					var inside := (1.0 - maxf(-d.dot(way), edge)) / (1.0 - edge)
					strength *= 1.0 - pow(maxf(inside, 0.0001), spot.spot_angle_attenuation)
				if strength < 0.002:
					continue
				var color := power * strength
				var i := (x + count.x * (y + count.y * z)) * 9
				light[i] += color * 0.282095
				light[i + 1] += color * (0.488603 * d.y)
				light[i + 2] += color * (0.488603 * d.z)
				light[i + 3] += color * (0.488603 * d.x)
				light[i + 4] += color * (1.092548 * d.x * d.y)
				light[i + 5] += color * (1.092548 * d.y * d.z)
				light[i + 6] += color * (0.315392 * (3.0 * d.z * d.z - 1.0))
				light[i + 7] += color * (1.092548 * d.x * d.z)
				light[i + 8] += color * (0.546274 * (d.x * d.x - d.y * d.y))


static func _tetrahedra(cells: Vector3i, count: Vector3i) -> PackedInt32Array:
	var strides := Vector3i(1, count.x, count.x * count.y)
	var made := PackedInt32Array()
	for z: int in cells.z:
		for y: int in cells.y:
			for x: int in cells.x:
				var first := x + strides.y * y + strides.z * z
				for way: Vector3i in WAYS:
					var second := first + strides[way.x]
					var third := second + strides[way.y]
					made.append_array([first, second, third, third + strides[way.z]])
	return made


## The planes that lead from any place to its tetrahedron. Each takes six numbers: the
## plane, then where to go on either side. A number below 0 is a tetrahedron, from -1 down.
static func _tree(cells: Vector3i, corner: Vector3, step: Vector3) -> PackedInt32Array:
	var total := cells.x * cells.y * cells.z
	var tree := PackedByteArray()
	tree.resize((total - 1 + total * 5) * 24)
	var used := [0]
	_split(tree, used, Vector3i.ZERO, cells, cells, corner, step)
	return tree.to_int32_array()


static func _split(tree: PackedByteArray, used: Array, from: Vector3i, to: Vector3i, cells: Vector3i, corner: Vector3, step: Vector3) -> int:
	var here: int = used[0]
	var size := to - from
	if size != Vector3i.ONE:
		used[0] += 1
		var axis := size.max_axis_index()
		var middle := from[axis] + size[axis] / 2
		var low := to
		var high := from
		low[axis] = middle
		high[axis] = middle
		var normal := Vector3.ZERO
		normal[axis] = 1.0
		var over := _split(tree, used, high, to, cells, corner, step)
		_plane(tree, here, normal, corner[axis] + middle * step[axis], over, _split(tree, used, from, low, cells, corner, step))
		return here
	used[0] += 5
	var at := corner + Vector3(from) * step
	var first := -1 - 6 * (from.x + cells.x * (from.y + cells.y * from.z))
	var xy := Vector3(1.0 / step.x, -1.0 / step.y, 0)
	var yz := Vector3(0, 1.0 / step.y, -1.0 / step.z)
	var xz := Vector3(1.0 / step.x, 0, -1.0 / step.z)
	_plane(tree, here, xy, xy.dot(at), here + 1, here + 3)
	_plane(tree, here + 1, yz, yz.dot(at), first, here + 2)
	_plane(tree, here + 2, xz, xz.dot(at), first - 1, first - 2)
	_plane(tree, here + 3, xz, xz.dot(at), first - 3, here + 4)
	_plane(tree, here + 4, yz, yz.dot(at), first - 4, first - 5)
	return here


static func _plane(tree: PackedByteArray, node: int, normal: Vector3, far: float, over: int, under: int) -> void:
	var at := node * 24
	tree.encode_float(at, normal.x)
	tree.encode_float(at + 4, normal.y)
	tree.encode_float(at + 8, normal.z)
	tree.encode_float(at + 12, far)
	tree.encode_s32(at + 16, over)
	tree.encode_s32(at + 20, under)
