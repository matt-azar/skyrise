class_name CathedralCloister
## What the scripts of the cloister and the chapter house share: plants from
## tools/cathedral/cloister_garden.py, smoke, and small things to carry.

const GARDEN := "res://art/models/cathedral_cloister_garden/garden.glb"
const LEAF := "res://game/props/cathedral/cloister_leaf.gdshader"
const VESTMENT := "res://game/props/cathedral/cloister_vestment.gdshader"
const SILVER := "#b9bcc2 r0.22 m0.95"
const BRASS := "#a8843f r0.32 m0.9"
const IRON := "#25272a r0.55 m0.7"
const OAK := "cathedral_oak_loose"

static var _meshes: Dictionary[String, Mesh] = {}
static var _cloths: Dictionary[Color, ShaderMaterial] = {}
static var _leaf: ShaderMaterial
static var _puff: StandardMaterial3D


## The mesh of a scan with one part, which every caller shares.
static func scan(name: String) -> Mesh:
	if not _meshes.has(name):
		var scene := (load("res://art/models/%s/%s.gltf" % [name, name]) as PackedScene).instantiate()
		_meshes[name] = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		scene.free()
	return _meshes[name]


## The cloth of a vestment, in one of the colors of the church's year.
static func vestment(color: Color) -> ShaderMaterial:
	if not _cloths.has(color):
		var made := ShaderMaterial.new()
		made.shader = load(VESTMENT) as Shader
		var was := scan("cathedral_cloister_chasuble").surface_get_material(0) as BaseMaterial3D
		made.set_shader_parameter(&"map", was.albedo_texture)
		made.set_shader_parameter(&"bumps", was.normal_texture)
		made.set_shader_parameter(&"cloth", color)
		_cloths[color] = made
	return _cloths[color]


static func plant(id: String) -> Mesh:
	if not _meshes.has(id):
		var scene := (load(GARDEN) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(node.name)] = (node as MeshInstance3D).mesh
		scene.free()
	return _meshes[id]


static func leaf() -> ShaderMaterial:
	if _leaf == null:
		_leaf = ShaderMaterial.new()
		_leaf.shader = load(LEAF) as Shader
	return _leaf


static func grow(to: Node3D, id: String, where := Transform3D.IDENTITY) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = plant(id)
	node.transform = where
	node.material_override = leaf()
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(node)
	return node


static func grow_many(to: Node3D, id: String, places: Array[Transform3D], tint := Color.WHITE) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = tint != Color.WHITE
	many.mesh = plant(id)
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
		if many.use_colors:
			many.set_instance_color(i, tint * (0.88 + 0.06 * (i % 5)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = leaf()
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(node)
	return node


static func near(node: Node3D, reach: float) -> bool:
	var player := node.get_tree().get_first_node_in_group(&"player") as Node3D
	return player != null and absf(player.global_position.y - node.global_position.y) < 3.5 and player.global_position.distance_to(node.global_position) < reach


## Turns something to use on or off, so that one which is off hides nothing behind it.
static func allow(thing: Interactable, on: bool) -> void:
	thing.enabled = on
	thing.collision_layer = Interactable.LAYER if on else 0


## A few soft puffs that rise. Cheap: sixteen small cards at most.
static func smoke(amount := 14) -> CPUParticles3D:
	if _puff == null:
		var fade := GradientTexture2D.new()
		fade.fill = GradientTexture2D.FILL_RADIAL
		fade.fill_from = Vector2(0.5, 0.5)
		fade.fill_to = Vector2(0.5, 0.0)
		fade.width = 64
		fade.height = 64
		fade.gradient = Gradient.new()
		fade.gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		fade.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
		_puff = StandardMaterial3D.new()
		_puff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_puff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_puff.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_puff.vertex_color_use_as_albedo = true
		_puff.albedo_texture = fade
	var card := QuadMesh.new()
	card.size = Vector2(0.2, 0.2)
	card.material = _puff
	var made := CPUParticles3D.new()
	made.mesh = card
	made.amount = amount
	made.lifetime = 3.0
	made.emitting = false
	made.local_coords = false
	made.direction = Vector3.UP
	made.spread = 16.0
	made.gravity = Vector3(0, 0.12, 0)
	made.initial_velocity_min = 0.08
	made.initial_velocity_max = 0.2
	made.angle_max = 360.0
	made.scale_amount_min = 0.7
	made.scale_amount_max = 1.3
	var wider := Curve.new()
	wider.max_value = 4.0
	wider.add_point(Vector2(0, 0.3))
	wider.add_point(Vector2(1, 3.2))
	made.scale_amount_curve = wider
	var thin := Gradient.new()
	thin.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	thin.colors = PackedColorArray([Color(0.7, 0.72, 0.78, 0.0), Color(0.7, 0.72, 0.78, 0.2), Color(0.6, 0.64, 0.74, 0.0)])
	made.color_ramp = thin
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made
