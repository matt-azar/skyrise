class_name MobyInnParts
## Shapes and small helpers for the Spouter-Inn. The shapes are in inn_models.glb,
## which tools/assets/moby_inn_models.py makes. Their colors are in the points,
## and a tint goes over them.

const FILE := "res://game/props/moby/inn_models.glb"
const PICTURES := "res://art/textures/moby_inn/"
const BONE := "#ddd2b8 r0.5"
const IRON := "#26282a r0.6 m0.6"
const BRASS := "#9a7a3e r0.4 m0.85"
const PEWTER := "#7d7f80 r0.45 m0.8"
## Things in this group have in_the_night(), called while a guest sleeps.
const NIGHT := &"moby_inn_night"
const SLATE := &"moby_inn_slate"

static var _meshes: Dictionary[String, Mesh] = {}
static var _paints: Dictionary[String, StandardMaterial3D] = {}


static func mesh(id: String) -> Mesh:
	if _meshes.is_empty():
		var scene := (load(FILE) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(node.name)] = (node as MeshInstance3D).mesh
		scene.free()
	return _meshes[id]


## Adds one of the shapes. `tint` is a color such as "#4f6b45".
static func add(to: Prop, id: String, at := Vector3.ZERO, parent: Node3D = null, tint := "#ffffff", rough := 0.8) -> MeshInstance3D:
	var node := to.part(mesh(id), at, parent if parent != null else to as Node3D)
	node.material_override = _paint(tint, rough)
	return node


## A shape by itself, for something held in the hand.
static func loose(id: String, at := Vector3.ZERO, tint := "#ffffff") -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh(id)
	node.position = at
	node.material_override = _paint(tint, 0.8)
	return node


static func _paint(tint: String, rough: float) -> StandardMaterial3D:
	var key := "%s %s" % [tint, rough]
	if not _paints.has(key):
		var made := StandardMaterial3D.new()
		made.vertex_color_use_as_albedo = true
		made.albedo_color = Color(tint)
		made.roughness = rough
		_paints[key] = made
	return _paints[key]


## The counterpane's patchwork, laid on from every side.
static func patchwork() -> StandardMaterial3D:
	if not _paints.has("patchwork"):
		var made := picture("quilt", 0.95)
		made.normal_enabled = true
		made.normal_texture = load(PICTURES + "quilt_normal.jpg") as Texture2D
		made.normal_scale = 0.8
		made.uv1_triplanar = true
		made.uv1_triplanar_sharpness = 6.0
		made.uv1_scale = Vector3.ONE * 0.72
		_paints["patchwork"] = made
	return _paints["patchwork"]


## One of the eight engravings, wrapped around the front of a tooth.
static func engraved(cell: int) -> StandardMaterial3D:
	var key := "engraved %d" % cell
	if not _paints.has(key):
		var made := picture("scrimshaw", 0.42)
		made.uv1_scale = Vector3(0.25, 0.5, 1)
		made.uv1_offset = Vector3((cell % 4) * 0.25, (cell / 4) * 0.5, 0)
		_paints[key] = made
	return _paints[key]


static func picture(id: String, rough := 0.8) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_texture = load(PICTURES + id + ".jpg") as Texture2D
	made.roughness = rough
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return made


static func sand() -> StandardMaterial3D:
	if not _paints.has("sand"):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(PICTURES + "sand.png") as Texture2D
		made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		made.roughness = 1.0
		_paints["sand"] = made
	return _paints["sand"]


## A flat picture facing +Z.
static func panel(to: Prop, size: Vector2, at: Vector3, look: Material, parent: Node3D = null) -> MeshInstance3D:
	var sheet := QuadMesh.new()
	sheet.size = size
	sheet.material = look
	return to.part(sheet, at, parent if parent != null else to as Node3D)


## Lets the player point at a thing, or straight through it.
static func allow(thing: Interactable, now: bool) -> void:
	thing.enabled = now
	thing.collision_layer = Interactable.LAYER if now else 0


static func player_near(node: Node3D, reach: float) -> bool:
	var player := node.get_tree().get_first_node_in_group(&"player") as Node3D
	return player != null and absf(player.global_position.y - node.global_position.y) < 3.0 and player.global_position.distance_to(node.global_position) < reach


## A number the whole inn shares, such as the pence owed. It is saved.
static func tally(from: Node, id: String, more := 0) -> int:
	var ship := Pequod.of(from)
	if ship == null:
		return more
	var now := int(ship.memory.get("inn_" + id, 0)) + more
	if more != 0:
		ship.memory["inn_" + id] = now
		from.get_tree().call_group(SLATE, &"refresh")
	return now


## A double handful of what the plane took off, to kindle something with.
static func give_shavings(player: Player) -> void:
	var held := Held.new(&"shavings", "Handful of shavings", Vector3(0.2, 0.08, 0.14))
	var heap := loose("shavings")
	heap.scale = Vector3(0.36, 0.9, 0.6)
	held.add_child(heap)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.1, 0.3, 0)), Vector3(0.18, -0.3, -0.5))
	Hands.of(player).take(held)


## A soft round puff for smoke.
static func puff() -> QuadMesh:
	var glow := GradientTexture2D.new()
	glow.gradient = Gradient.new()
	glow.gradient.set_color(0, Color(1, 1, 1, 1))
	glow.gradient.set_color(1, Color(1, 1, 1, 0))
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(0.98, 0.5)
	glow.width = 64
	glow.height = 64
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.vertex_color_use_as_albedo = true
	look.albedo_color = Color("a89a88")
	look.albedo_texture = glow
	look.proximity_fade_enabled = true
	look.proximity_fade_distance = 0.25
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * 0.7
	sheet.material = look
	return sheet


## Smoke that comes and goes, at its thickest `most`.
static func fading(most: float) -> Gradient:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, most), Color(1, 1, 1, 0)])
	return ramp
