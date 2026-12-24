class_name HauntedUnder
## Shapes the cellar's props share: sculpted meshes, stenciled moths and lilies.
## tools/assets/haunted_under.py sculpts the meshes.

const FOLDER := "res://game/props/haunted/under/"
const PAINT := "res://art/textures/haunted_under/"
const LILY := &"lily"

static var _stencils: Dictionary[String, StandardMaterial3D] = {}


## A sculpted mesh by name, such as "skull".
static func sculpted(id: String) -> Mesh:
	return load(FOLDER + id + ".obj") as Mesh


static func statue(prop: Prop, id: String, material: String, at := Vector3.ZERO, parent: Node3D = prop) -> MeshInstance3D:
	var made := prop.part(sculpted(id), at, parent)
	made.material_override = Blocks.material(material)
	return made


## A picture from art/textures/haunted_under laid on a wall or floor. It faces +Z.
static func stencil(prop: Prop, picture: String, size: Vector2, at: Vector3, color: Color, parent: Node3D = prop, glow := 0.0) -> MeshInstance3D:
	var key := "%s %s %s" % [picture, color.to_html(), glow]
	if not _stencils.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(PAINT + picture + ".png") as Texture2D
		made.albedo_color = color
		made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		made.roughness = 0.9
		made.cull_mode = BaseMaterial3D.CULL_DISABLED
		if glow > 0.0:
			made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_stencils[key] = made
	var sheet := QuadMesh.new()
	sheet.size = size
	sheet.material = _stencils[key]
	var node := prop.part(sheet, at, parent)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 16.0
	return node


## A white lily lying along +X, its flower at the far end.
static func lily(parent: Node3D, at := Vector3.ZERO, yaw := 0.0) -> Node3D:
	var flower := Node3D.new()
	flower.position = at
	flower.rotation.y = yaw
	parent.add_child(flower)
	var green := Blocks.material("#3d5a2c r0.7")
	Blocks.add_mesh(flower, "Stem", HauntedShapes.tube(PackedVector3Array([Vector3(-0.2, 0.008, 0), Vector3(-0.05, 0.02, 0.01), Vector3(0.1, 0.035, 0)]), 0.004, green, 6), Vector3.ZERO)
	for i: int in 3:
		var leaf := Blocks.add_mesh(flower, "Leaf%d" % i, HauntedShapes.sphere(Vector3(0.12, 0.004, 0.022), green, 8), Vector3(-0.12 + i * 0.06, 0.018, 0.02 * (1 if i % 2 == 0 else -1)))
		leaf.rotation = Vector3(0, 0.6 * (1 if i % 2 == 0 else -1), 0.25)
	var bloom := Node3D.new()
	bloom.position = Vector3(0.1, 0.036, 0)
	bloom.rotation.z = -1.2
	flower.add_child(bloom)
	var white := Blocks.material("#f2ecdc r0.5")
	for i: int in 6:
		var arm := Node3D.new()
		arm.rotation.y = TAU * i / 6.0
		bloom.add_child(arm)
		var petal := Blocks.add_mesh(arm, "Petal", HauntedShapes.sphere(Vector3(0.036, 0.1, 0.008), white, 10), Vector3(0, 0.045, 0.024))
		petal.rotation.x = 0.55
	for i: int in 3:
		var thread := Blocks.add_mesh(bloom, "Thread%d" % i, HauntedShapes.tube(PackedVector3Array([Vector3.ZERO, Vector3(0.012, 0.075, 0).rotated(Vector3.UP, i * 2.1)]), 0.0015, Blocks.material("#c8862a r0.7"), 4), Vector3.ZERO)
		thread.visibility_range_end = 6.0
	Blocks.light_from_probes(flower)
	return flower


static func lily_to_hold() -> Held:
	var held := Held.new(LILY, "White lily", Vector3(0.4, 0.06, 0.12))
	held.pose = Transform3D(Basis.from_euler(Vector3(0.2, 0.5, 0.9)), Vector3(0.2, -0.24, -0.5))
	lily(held)
	return held


## Runs a timer only while the player is on this storey and near.
static func near(prop: Node3D, reach: float) -> bool:
	var house := HauntedHouse.of(prop)
	return house != null and house.distance(prop.global_position) < reach
