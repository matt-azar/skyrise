class_name P85
## What the scripts of 85 share: where everything stands (data/finale/p85.json, written by
## tools/finale/p85_places.py), its models, and materials that know the low sun.

const DATA := "res://data/finale/p85.json"
const MODELS := "res://art/models/finale_p85/%s.glb"
const CLOUDS := "res://art/models/finale_p85/%s.res"
const LEAVES := "res://art/textures/finale_p85_leaves/%s.png"
const BARK := "res://art/textures/greenhouse_bark/%s.jpg"
const OLD_BARK := "res://art/textures/museum_bark/%s.jpg"
const LEAF_SHADER := preload("res://game/props/finale/purgatorio/p85_leaf.gdshader")
const BARK_SHADER := preload("res://game/props/finale/purgatorio/p85_bark.gdshader")
const STONE_SHADER := preload("res://game/props/finale/purgatorio/p85_stone.gdshader")
const FRUIT_SHADER := preload("res://game/props/finale/purgatorio/p85_fruit.gdshader")
const MARBLE := Color("#c9b699")
const FRUITS := {
	"apple": {"skin": Color("#c9b13a"), "blush": Color("#a81c10"), "streaks": 1.0, "gloss": 0.5},
	"orange": {"skin": Color("#e08a1c"), "blush": Color("#d9660c"), "streaks": 0.0, "gloss": 0.35, "pores": 0.12},
	"pomegranate": {"skin": Color("#c65a34"), "blush": Color("#9c1a16"), "streaks": 0.3, "gloss": 0.35, "stem": Color("#a8432a")},
	"fig": {"skin": Color("#6d7a35"), "blush": Color("#43213f"), "streaks": 1.4, "gloss": 0.12},
	"dante": {"skin": Color("#efc044"), "blush": Color("#dd6a1c"), "streaks": 0.5, "gloss": 0.7, "gold": 0.16},
}

static var _data: Dictionary = {}
static var _maps: Dictionary[String, ImageTexture] = {}
static var _meshes: Dictionary[String, Mesh] = {}
static var _materials: Array[WeakRef] = []
static var _grown := 0.0


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(DATA)
	return _data


static func place(of: Variant) -> Vector3:
	var numbers: Array = of
	return Vector3(numbers[0], numbers[1], numbers[2])


## Reads the large files. Runs on the thread that reads the floor.
static func warm() -> void:
	data()
	for id: String in ["sun", "sun_grown"]:
		if not _maps.has(id):
			_maps[id] = ImageTexture.create_from_image(load(CLOUDS % id) as Image)


## Lets go of them when the player leaves.
static func forget() -> void:
	_maps.clear()
	_meshes.clear()
	_materials.clear()
	_data.clear()
	_grown = 0.0


## A material whose shader includes p85_sun.gdshaderinc.
static func material(shader: Shader, floor_: Node3D, values: Dictionary = {}) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = shader
	for id: String in values:
		made.set_shader_parameter(id, values[id])
	give_sun(made, floor_)
	return made


static func give_sun(made: ShaderMaterial, floor_: Node3D) -> void:
	warm()
	var box: Array = data().sun_map
	var small: Array = data().sun_grown
	var texel: float = data().texel
	made.set_shader_parameter(&"sun_map", _maps["sun"])
	made.set_shader_parameter(&"sun_grown", _maps["sun_grown"])
	made.set_shader_parameter(&"sun_box", Vector4(box[0], box[1], 1.0 / (box[2] * texel), 1.0 / (box[3] * texel)))
	made.set_shader_parameter(&"sun_grown_box", Vector4(small[0], small[1], 1.0 / (small[2] * texel), 1.0 / (small[3] * texel)))
	made.set_shader_parameter(&"sun_origin", floor_.global_position)
	made.set_shader_parameter(&"sun_way", place(data().sun))
	made.set_shader_parameter(&"sun_u", place(data().sun_u))
	made.set_shader_parameter(&"sun_v", place(data().sun_v))
	made.set_shader_parameter(&"grown", _grown)
	_materials.append(weakref(made))


static func is_low() -> bool:
	return Settings.in_use().finale_detail < 0.25


## The shadow of the tree that the player planted, from 0 to 1, on everything.
static func cast_grown(share: float) -> void:
	_grown = share
	for held: WeakRef in _materials:
		var made := held.get_ref() as ShaderMaterial
		if made != null:
			made.set_shader_parameter(&"grown", share)


static func marble(floor_: Node3D, color := MARBLE, roughness := 0.55, more: Dictionary = {}) -> ShaderMaterial:
	var values := {"color": color, "roughness": roughness}
	values.merge(more, true)
	return material(STONE_SHADER, floor_, values)


static func bark(floor_: Node3D, old: bool, values: Dictionary = {}) -> ShaderMaterial:
	var from := OLD_BARK if old else BARK
	var made := {"bark_color": load(from % "color"), "bark_normal": load(from % "normal")}
	made.merge(values, true)
	return material(BARK_SHADER, floor_, made)


static func leaf(floor_: Node3D, values: Dictionary = {}) -> ShaderMaterial:
	var made := {"leaves": load(LEAVES % "color"), "tilts": load(LEAVES % "tilt")}
	made.merge(values, true)
	return material(LEAF_SHADER, floor_, made)


static func fruit(floor_: Node3D, kind: String, values: Dictionary = {}) -> ShaderMaterial:
	var made: Dictionary = (FRUITS[kind] as Dictionary).duplicate()
	made.merge(values, true)
	return material(FRUIT_SHADER, floor_, made)


## One mesh of a model in art/models/finale_p85.
static func mesh(model: String, part: String) -> Mesh:
	var key := model + "/" + part
	if not _meshes.has(key):
		var scene := (load(MODELS % model) as PackedScene).instantiate()
		for node: Node in scene.get_children():
			var piece := node as MeshInstance3D
			if piece != null:
				_meshes[model + "/" + String(piece.name)] = piece.mesh
		scene.free()
	return _meshes[key]


## Something carved by tools/finale/p85_things.py, solid if it should be.
static func carved(model: String, made: Material, under: Node3D, at: Transform3D, solid: CollisionObject3D = null) -> MeshInstance3D:
	mesh(model, "solid")
	var piece := shown(_meshes[model + "/" + (_meshes.keys().filter(func(id: String) -> bool: return id.begins_with(model + "/part_"))[0] as String).get_slice("/", 1)], made, under, at)
	if solid != null:
		add_solid(solid, mesh(model, "solid"), at)
	return piece


static func add_solid(body: CollisionObject3D, from: Mesh, at: Transform3D) -> CollisionShape3D:
	var node := CollisionShape3D.new()
	node.shape = from.create_trimesh_shape()
	node.transform = at
	body.add_child(node)
	return node


static func shown(what: Mesh, made: Material, under: Node3D, at := Transform3D.IDENTITY) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = what
	node.material_override = made
	node.transform = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(node)
	return node


## Leaves, fruit or grass from a packed cloud. `share` takes only the first of them.
static func cloud(name: String, what: Mesh, share := 1.0) -> MultiMesh:
	var from := (load(CLOUDS % name) as P85Cloud).buffer
	return many(from.slice(0, int(from.size() / 16 * share) * 16), what)


static func many(buffer: PackedFloat32Array, what: Mesh) -> MultiMesh:
	var made := MultiMesh.new()
	made.transform_format = MultiMesh.TRANSFORM_3D
	made.use_custom_data = true
	made.mesh = what
	made.instance_count = buffer.size() / 16
	made.buffer = buffer
	return made


static func strew(what: MultiMesh, made: Material, under: Node3D, at := Transform3D.IDENTITY, from := 0.0, to := 0.0) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = what
	node.material_override = made
	node.transform = at
	node.visibility_range_begin = from
	node.visibility_range_end = to
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(node)
	return node


## The same in parts of `wide` meters each, so that those out of sight aren't drawn.
static func strew_in_parts(from: PackedFloat32Array, wide: float, what: Mesh, made: Material, under: Node3D) -> Array[MultiMeshInstance3D]:
	var parts: Dictionary[Vector3i, PackedFloat32Array] = {}
	for i: int in range(0, from.size(), 16):
		var spot := Vector3i((Vector3(from[i + 3], from[i + 7], from[i + 11]) / wide).floor())
		if not parts.has(spot):
			parts[spot] = PackedFloat32Array()
		parts[spot].append_array(from.slice(i, i + 16))
	var result: Array[MultiMeshInstance3D] = []
	for spot: Vector3i in parts:
		result.append(strew(many(parts[spot], what), made, under))
	return result


static func turned(at: Vector3, degrees: float, size := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)).scaled(Vector3.ONE * size), at)
