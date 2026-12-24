class_name RomeField
## What the things on the field at Philippi share: banners, the model armies, and how
## Brutus's side and Caesar's are told apart.

enum Side { REPUBLIC, CAESAR }

const PALE := Color(0.62, 0.57, 0.45)
const CRIMSON := Color(0.42, 0.03, 0.035)
const PIECES := "res://art/models/rome_field_pieces/rome_field_pieces.glb"
const POLE := "#4c3420 r0.8"
const GILT := "#a37c34 r0.38 m0.85"

static var _pieces: Dictionary[String, Mesh] = {}


## A cloth hanging from its origin, facing +Z.
static func cloth(size: Vector2, side: int, device := true, torn := 0.12) -> MeshInstance3D:
	var sheet := PlaneMesh.new()
	sheet.orientation = PlaneMesh.FACE_Z
	sheet.size = size
	sheet.subdivide_width = 10
	sheet.subdivide_depth = 10
	sheet.center_offset = Vector3(0, -size.y / 2.0, 0)
	var dye := ShaderMaterial.new()
	dye.shader = load("res://game/props/rome/field_cloth.gdshader") as Shader
	dye.set_shader_parameter(&"color", CRIMSON if side == Side.CAESAR else PALE)
	dye.set_shader_parameter(&"paint", Color(0.62, 0.44, 0.16) if side == Side.CAESAR else Color(0.16, 0.12, 0.1))
	dye.set_shader_parameter(&"device", (1 if side == Side.CAESAR else 2) if device else 0)
	dye.set_shader_parameter(&"size", size)
	dye.set_shader_parameter(&"torn", torn)
	sheet.material = dye
	var node := MeshInstance3D.new()
	node.mesh = sheet
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node


## A pole with a crossbar and a cloth. Its foot is at the node's origin.
static func standard(prop: Prop, to: Node3D, side: int, tall := 2.9, wide := 0.72, torn := 0.12) -> Node3D:
	var made := prop.pivot(Vector3.ZERO, to)
	prop.cylinder(0.021, tall, Vector3(0, tall / 2.0, 0), POLE, made)
	var bar := prop.cylinder(0.014, wide + 0.12, Vector3(0, tall - 0.22, 0.03), POLE, made)
	bar.rotation.z = PI / 2
	for x: float in [-1.0, 1.0]:
		prop.ball(0.024, Vector3(x * (wide / 2.0 + 0.06), tall - 0.22, 0.03), GILT, made)
	if side == Side.CAESAR: # A spear's head on one, a wreath on the other.
		prop.lathe([Vector2(0, 0), Vector2(0.026, 0.02), Vector2(0.034, 0.06), Vector2(0, 0.2)], Vector3(0, tall, 0), GILT, made)
	else:
		var wreath := TorusMesh.new()
		wreath.inner_radius = 0.055
		wreath.outer_radius = 0.085
		wreath.rings = 20
		wreath.ring_segments = 8
		wreath.material = Blocks.material(GILT)
		prop.part(wreath, Vector3(0, tall + 0.08, 0), made).rotation.x = PI / 2
	var hung := cloth(Vector2(wide, wide * 1.55), side, true, torn)
	hung.position = Vector3(0, tall - 0.23, 0.035)
	made.add_child(hung)
	return made


## One of the model army's meshes: foot, horse, standard or tents, for a side.
static func piece(id: String, side: int) -> Mesh:
	if _pieces.is_empty():
		var scene := (load(PIECES) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			var mesh := (node as MeshInstance3D).mesh
			var paint := StandardMaterial3D.new()
			paint.vertex_color_use_as_albedo = true
			paint.roughness = 0.6
			mesh.surface_set_material(0, paint)
			_pieces[String(node.name)] = mesh
		scene.free()
	return _pieces["%s_%d" % [id, side]]


## Takes numbered answers off the screen. Asking `Captions` would make it again if the game is
## already closing.
static func ask_no_more(from: Node) -> void:
	if is_instance_valid(Captions._shown) and Captions._shown.is_inside_tree():
		Captions.offer(from, [])


## `Hands.has`, without giving the player hands while the floor is still being put together.
static func holds(from: Node, id: String) -> bool:
	var player := from.get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.camera == null or not player.camera.has_node(^"Hands"):
		return false
	return Hands.has(from, id)


## A flat color that needs no light, for marks on the table.
static func glow(color: Color) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	made.albedo_color = color
	made.cull_mode = BaseMaterial3D.CULL_DISABLED
	return made
