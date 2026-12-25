class_name LullFront
## What the shop and the foyer share: cloth, pictures, merged parts and the raid.

const TEXTURES := "res://art/textures/jazz_front/"
const WOOD := "jazz_front_oak" # The shop.
const DARK_WOOD := "jazz_wood_loose" # The club.
const COPPER := "#c77a55 r0.3 m0.9"
const BRASS := "#b8924e r0.32 m0.9"
const IRON := "#2b2a2b r0.55 m0.6"
const NICKEL := "#c9c8c4 r0.25 m1"
const NAVY := "#18203f r0.6"
const CORAL := "#d9694f r0.55"
const IVORY := "#e6dabd r0.6"
const KRAFT := "#a9804f r0.9"
const BLACK := "#0e0d10 r0.25"
const INK := Color("1e2136")
## What is sold by the yard: name, material, cents a yard.
const CLOTHS: Array[Array] = [
	["calico", "jazz_front_calico", 19], ["gingham", "jazz_front_gingham", 22], ["dotted Swiss", "jazz_front_dots", 35],
	["mattress ticking", "jazz_front_ticking", 28], ["shirting", "jazz_front_stripe", 41], ["tweed", "jazz_front_tweed", 95],
	["plain cotton", "#ddd0b2 r0.95", 12],
]

static var _pictures: Dictionary[String, StandardMaterial3D] = {}


## A material that shows one of the front's pictures.
static func picture(id: String) -> StandardMaterial3D:
	if not _pictures.has(id):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(TEXTURES + id + ".jpg") as Texture2D
		made.roughness = 0.75
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_pictures[id] = made
	return _pictures[id]


static func sheet(id: String, size: Vector2) -> QuadMesh:
	var mesh := QuadMesh.new()
	mesh.size = size
	mesh.material = picture(id)
	return mesh


## Joins the still parts under a node, which are then drawn together.
static func merge(root: Node3D) -> void:
	Lobby.merge(root).name = "Still"


## Many short words as one flat mesh: [text, height, middle] each.
static func lettering(items: Array[Array], material: String, font: String) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material(material))
	for item: Array in items:
		var word := TextMesh.new()
		word.text = item[0]
		word.font = Lettering.font(font)
		word.font_size = 32
		word.pixel_size = float(item[1]) / 32.0
		word.depth = 0.0
		word.curve_step = 4.0
		tool.append_from(LooseMesh.of(Shapes.arrays_of(word)), 0, Transform3D(Basis.IDENTITY, item[2]))
	return tool.commit()


## Calls `action` with true when the club hides, and with false when it comes back.
static func on_raid(prop: Node, action: Callable) -> void:
	FloorManager.when_complete(func() -> void:
		var club := Lull.of(prop) if is_instance_valid(prop) else null
		if club == null:
			return
		club.raided.connect(action)
		if club.hiding:
			action.call(true))


## Does something once nobody can see `at`. At once if the prop is alone, as in a test.
static func unseen(prop: Node3D, at: Vector3, action: Callable) -> void:
	var club := Lull.of(prop)
	if club != null:
		club.when_unseen(prop, at, action)
	else:
		action.call()


static func player_near(prop: Node3D, at: Vector3, reach: float) -> bool:
	var player := prop.get_tree().get_first_node_in_group(&"player") as Node3D
	return player != null and player.global_position.distance_to(prop.to_global(at)) < reach


## A puff of dust that hangs a moment and settles.
static func puff(prop: Node3D, at: Vector3) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_texture = load(TEXTURES + "dust.png") as Texture2D
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_color.a = 0.55
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * 0.22
	mesh.material = material
	for i: int in 4:
		var cloud := MeshInstance3D.new()
		cloud.mesh = mesh
		cloud.position = at + Vector3(randf_range(-0.05, 0.05), 0, randf_range(0, 0.05))
		cloud.scale = Vector3.ONE * 0.4
		prop.add_child(cloud)
		var tween := cloud.create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(cloud, "position", cloud.position + Vector3(randf_range(-0.14, 0.14), randf_range(-0.05, 0.12), randf_range(0.05, 0.22)), 1.6)
		tween.tween_property(cloud, "scale", Vector3.ONE * randf_range(1.0, 1.6), 1.6)
		tween.tween_property(cloud, "transparency", 1.0, 1.6)
		tween.chain().tween_callback(cloud.queue_free)


## Outline of a flat bolt of cloth, standing on its underside.
static func bolt_outline(wide: float, high: float) -> PackedVector2Array:
	var r := minf(wide, high) / 2.0
	var points := PackedVector2Array()
	for side: int in 2:
		for i: int in 5:
			var angle := -PI / 2.0 + PI * i / 4.0 + side * PI
			var middle := Vector2((wide / 2.0 - r) * (1.0 if side == 0 else -1.0), r)
			points.append(middle + Vector2(cos(angle), sin(angle)) * r)
	return points


## A length of cloth, folded, to carry.
static func cloth(prop: Prop, kind: int, quarters: int) -> Held:
	var thick := 0.018 + 0.006 * quarters
	var held := Held.new(&"jazz_cloth", "%s of %s" % [yards(quarters), CLOTHS[kind][0]], Vector3(0.28, thick, 0.2))
	for i: int in 3:
		prop.rounded(Vector3(0.28 - i * 0.004, thick / 3.0, 0.2 - i * 0.006), 0.005, Vector3(0, thick * (i + 0.5) / 3.0, i * 0.002), CLOTHS[kind][1], held)
	held.data = {"cloth": kind, "quarters": quarters}
	held.pose = Transform3D(Basis.from_euler(Vector3(0.45, 0.3, 0)), Vector3(0.18, -0.28, -0.5))
	held.mass = 0.1 * quarters
	return held


## "1¼ yards"
static func yards(quarters: int) -> String:
	var whole := quarters / 4
	var part: String = ["", "¼", "½", "¾"][quarters % 4]
	return "%s%s yard%s" % [whole if whole > 0 else "", part, "s" if quarters > 4 else ""]
