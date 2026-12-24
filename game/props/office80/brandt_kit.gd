class_name Office80Brandt
## What the things in Harold Brandt's office share.

const DATA := "res://data/office80/brandt.json"
const PICTURES := "res://art/textures/office80_brandt/"
const INK := Color("2a2622")
const HAND := Color("25356b")
const ENGRAVED := Color("241606")
const BRASS := "#b08a44 r0.35 m1"
## Brass for plaques: light enough to read the engraving in any light.
const PLAQUE := "#c8a45c r0.45 m0.25"
const IVORY := "#ece6d4 r0.5"

static var _data: Dictionary = {}
static var _wood: StandardMaterial3D


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(DATA)
	return _data


## Walnut whose grain is fixed to the part, for doors and drawers that move.
static func wood() -> StandardMaterial3D:
	if _wood == null:
		_wood = Blocks.material("office80_walnut").duplicate() as StandardMaterial3D
		_wood.uv1_world_triplanar = false
	return _wood


static func clad(node: MeshInstance3D, material: Material = null) -> MeshInstance3D:
	node.material_override = material if material != null else wood()
	return node


## A painted picture with the height of its brush strokes.
static func canvas(id: String) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = load(PICTURES + id + ".jpg") as Texture2D
	material.normal_enabled = true
	material.normal_texture = load(PICTURES + id + "_normal.jpg") as Texture2D
	material.roughness = 0.42
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material


## Joins the meshes directly under a node into one, so small parts draw together.
static func fuse(root: Node3D) -> void:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for node: Node in root.get_children():
		var piece := node as MeshInstance3D
		if piece == null or piece.mesh == null or not piece.visible:
			continue
		if piece.owner != null: # From the prop's scene, so its baked light goes by its name.
			continue
		var material := piece.material_override if piece.material_override != null else piece.mesh.surface_get_material(0)
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
			tools[material].begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[material].set_material(material)
		var arrays := piece.mesh.surface_get_arrays(0)
		for extra: int in [Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			arrays[extra] = null
		if arrays[Mesh.ARRAY_INDEX] == null: # SurfaceTool loses these beside parts that have an index.
			arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(range((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
		var plain := ArrayMesh.new()
		plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		tools[material].append_from(plain, 0, piece.transform)
		root.remove_child(piece)
		piece.free()
	var joined := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(joined)
	var whole := MeshInstance3D.new()
	whole.mesh = joined
	whole.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(whole)


## Space, Enter, E, a click or the pad's A.
static func acts(event: InputEvent) -> bool:
	return event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact")


## One step left or right from the keys, the stick or the mouse wheel, or 0.
static func step_of(event: InputEvent) -> int:
	if event.is_action_pressed(&"right"):
		return 1
	if event.is_action_pressed(&"left"):
		return -1
	var click := event as InputEventMouseButton
	if click != null and click.pressed:
		if click.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			return 1
		if click.button_index == MOUSE_BUTTON_WHEEL_UP:
			return -1
	return 0


static func ease_in(node: Node, to: NodePath, value: Variant, seconds: float) -> Tween:
	var tween := node.create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(node, to, value, seconds)
	return tween
