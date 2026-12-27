class_name MobyDeep
## What the parts of the sea floor share: the sculpted meshes, and materials that
## all sit in the same water. See deep_water.gdshaderinc.
##
## Everything down here is lit by the shaders, from the few lamps in LAMPS, so it
## looks the same baked or not and costs no real lights.

const MODELS: Array[String] = ["res://game/props/moby/deep_models.glb", "res://game/props/moby/deep_hull.glb"]
const SHADERS := "res://game/props/moby/deep_%s.gdshader"
const GRAIN := "res://art/textures/moby_deep_grain.png"

enum Lamp { TABLE, STREET, ORB, NEAR_PENS, FAR_PENS, STAIRS }

static var _meshes: Dictionary[String, Mesh] = {}
static var _waters: Array[ShaderMaterial] = []
static var _things: Dictionary[String, ShaderMaterial] = {}
static var _values: Dictionary[StringName, Variant] = {}
static var _spots := PackedVector4Array()
static var _colors := PackedVector3Array()


static func mesh(id: String) -> Mesh:
	if _meshes.is_empty():
		for file: String in MODELS:
			var scene := (load(file) as PackedScene).instantiate()
			for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
				_meshes[String(node.name)] = (node as MeshInstance3D).mesh
			scene.free()
	return _meshes[id]


## A material in the water. Every one made here hears about lamps, rings and feet.
static func water(shader: String, values: Dictionary = {}) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	take(made, shader)
	for key: StringName in values:
		made.set_shader_parameter(key, values[key])
	return made


## Puts a material of someone else's in the water.
static func take(made: ShaderMaterial, shader: String) -> void:
	made.shader = load(SHADERS % shader) as Shader
	made.set_shader_parameter(&"grain", load(GRAIN))
	if _spots.is_empty():
		_spots.resize(Lamp.size())
		_colors.resize(Lamp.size())
	made.set_shader_parameter(&"lamps", _spots)
	made.set_shader_parameter(&"lamp_colors", _colors)
	for key: StringName in _values:
		made.set_shader_parameter(key, _values[key])
	_waters.append(made)


## The ordinary material, shared by all that ask for the same.
static func thing(shine := 0.0, tint := Vector3.ONE) -> ShaderMaterial:
	var key := "%s %s" % [shine, tint]
	if not _things.has(key):
		_things[key] = water("thing", {&"shine": shine, &"tint": tint})
	return _things[key]


## Tells every material something.
static func tell(key: StringName, value: Variant) -> void:
	_values[key] = value
	for one: ShaderMaterial in _waters:
		one.set_shader_parameter(key, value)


## Lets go of the floor's materials when it is unloaded.
static func forget() -> void:
	_meshes.clear()
	_waters.clear()
	_things.clear()
	_values.clear()
	_spots.clear()
	_colors.clear()


static func set_lamp(which: Lamp, at: Vector3, reach: float, color: Vector3) -> void:
	if _spots.is_empty():
		_spots.resize(Lamp.size())
		_colors.resize(Lamp.size())
	_spots[which] = Vector4(at.x, at.y, at.z, reach)
	_colors[which] = color
	for one: ShaderMaterial in _waters:
		one.set_shader_parameter(&"lamps", _spots)
		one.set_shader_parameter(&"lamp_colors", _colors)


## Adds one of the sculpted things. They take no baked light and throw no shadow.
static func add(parent: Node3D, id: String, material: Material = null, at := Vector3.ZERO, turn := Vector3.ZERO) -> MeshInstance3D:
	var node := show_mesh(parent, mesh(id), material, at, turn)
	node.name = id.to_pascal_case()
	return node


static func show_mesh(parent: Node3D, shape: Mesh, material: Material = null, at := Vector3.ZERO, turn := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = material if material != null else thing()
	node.position = at
	node.rotation_degrees = turn
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


## Many of one thing. `luck` gives each its custom numbers.
static func many(parent: Node3D, shape: Mesh, material: Material, places: Array[Transform3D], luck: Array[Color], room: AABB) -> MultiMeshInstance3D:
	var all := MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.use_custom_data = true
	all.mesh = shape
	all.instance_count = places.size()
	for i: int in places.size():
		all.set_instance_transform(i, places[i])
		all.set_instance_custom_data(i, luck[i])
	all.custom_aabb = room
	var node := MultiMeshInstance3D.new()
	node.multimesh = all
	node.material_override = material
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


static func player_near(node: Node) -> Player:
	return node.get_tree().get_first_node_in_group(&"player") as Player


## Lets a sound ring out over the bed, and small lives light up as it passes.
static func ring(from: Node3D, strength := 1.0) -> void:
	var sea := from.get_tree().get_first_node_in_group(MobyDeepSea.GROUP) as MobyDeepSea
	if sea != null:
		sea.ring(from.global_position, strength)
