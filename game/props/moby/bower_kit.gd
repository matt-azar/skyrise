class_name MobyBower
## What the bower, the still pool and the white room share: their meshes, which
## tools/assets/moby_bower_models.py makes, their materials and what is remembered.

const FOLDER := "res://game/props/moby/"
const ART := "res://art/textures/moby_bower/"
const KEY := "bower"

static var _meshes: Dictionary[String, Mesh] = {}


## A mesh by its file and name, such as "green/loom".
static func mesh(id: String) -> Mesh:
	if not _meshes.has(id):
		var file := id.get_slice("/", 0)
		var scene := (load(FOLDER + "bower_%s.glb" % file) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes[file + "/" + node.name] = (node as MeshInstance3D).mesh
		scene.free()
	return _meshes[id]


static func add(to: Prop, id: String, material: Material, at := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var node := to.part(mesh(id), at, parent if parent != null else to)
	node.material_override = material
	return node


static func paint(shader: String, values := {}) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load(FOLDER + "bower_%s.gdshader" % shader) as Shader
	for key: String in values:
		made.set_shader_parameter(key, values[key])
	return made


static func picture(name: String) -> Texture2D:
	return load(ART + name) as Texture2D


## Materials that the sun of the bower falls on.
static func sunny(shader: String, from: Node3D, values := {}) -> ShaderMaterial:
	return paint(shader, {"dapple": picture("dapple.png"), "ground": from.global_position.y}.merged(values))


static func bone(from: Node3D, values := {}) -> ShaderMaterial:
	return sunny("bone", from, {"grain": load("res://art/textures/moby_plaster/color.jpg")}.merged(values))


static func timber(glow := 0.05) -> ShaderMaterial:
	return paint("timber", {"grain": load("res://art/textures/moby_timber/color.jpg"), "glow": glow})


static func player_of(node: Node) -> Player:
	return node.get_tree().get_first_node_in_group(&"player") as Player if node.is_inside_tree() else null


## How far the player is, or a great way if they are on another storey.
static func away(node: Node3D) -> float:
	var player := player_of(node)
	if player == null or absf(player.global_position.y - node.global_position.y) > 4.0:
		return INF
	return Vector2(player.global_position.x - node.global_position.x, player.global_position.z - node.global_position.z).length()


static func is_watched(from: Node, at: Vector3) -> bool:
	var ship := Pequod.of(from)
	return ship != null and ship.is_watched(at)


## Runs `action` every so often while the node lives.
static func every(node: Node, seconds: float, action: Callable) -> Timer:
	var timer := Timer.new()
	timer.wait_time = seconds
	timer.autostart = true
	timer.timeout.connect(action)
	node.add_child(timer)
	return timer


## A sheet of vapor that turns to the eye. Its foot is at `at`.
static func vapor(to: Prop, size: Vector2, at: Vector3, values := {}, parent: Node3D = null) -> MeshInstance3D:
	var sheet := QuadMesh.new()
	sheet.size = size
	sheet.center_offset = Vector3(0, size.y / 2.0, 0)
	var node := to.part(sheet, at, parent if parent != null else to)
	node.material_override = paint("jet", values)
	node.extra_cull_margin = size.x
	node.visibility_range_end = 0.0
	return node
