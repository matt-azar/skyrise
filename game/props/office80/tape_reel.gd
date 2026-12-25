class_name Office80Reel
## Reels of computer tape: how they look, and how they are carried. What is on
## them is in data/office80/tapes.json.

const RADIUS := 0.1335
const HELD_ID := "office80_reel"

static var _meshes: Dictionary[String, ArrayMesh] = {}


## A reel facing +Z, with its middle at the origin. An empty id gives the plain
## reel that takes up the tape.
static func make(id: String) -> Node3D:
	var reel := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = _body(id)
	body.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	reel.add_child(body)
	if not id.is_empty():
		var label := Label3D.new()
		label.text = String(Office80Tessera.reels()[id].label).replace("  ", "\n")
		label.font = Lettering.font("typed")
		label.font_size = 48
		label.pixel_size = 0.012 / 48.0
		label.line_spacing = -8.0
		label.outline_size = 0
		label.modulate = Color("26241f")
		label.position = Vector3(0, 0.082, 0.0102)
		label.visibility_range_end = 6.0
		reel.add_child(label)
	return reel


static func held(id: String) -> Held:
	var called := title(id).left(1).to_upper() + title(id).substr(1)
	var item := Held.new(StringName(HELD_ID + ":" + id), called, Vector3(RADIUS * 2.0, 0.025, RADIUS * 2.0))
	item.data["reel"] = id
	item.mass = 0.8
	item.pose = Transform3D(Basis.from_euler(Vector3(1.15, 0.25, 0)), Vector3(0.2, -0.24, -0.46))
	item.verb = "Read label"
	item.on_use = func(player: Player) -> void:
		Captions.say(player, String(Office80Tessera.reels()[id].label).replace("  ", " ") + ". It goes on a tape drive.")
	var reel := make(id)
	reel.rotation.x = -PI / 2.0
	reel.position.y = 0.012
	item.add_child(reel)
	return item


## The reel somebody carries, or "".
static func carried(from: Node) -> String:
	return String(Hands.carried(from).data.reel) if Hands.has(from, HELD_ID) else ""


static func title(id: String) -> String:
	return Office80Tessera.reels()[id].name


static func _body(id: String) -> ArrayMesh:
	if _meshes.has(id):
		return _meshes[id]
	var tint := Color("d8d2c0") if id.is_empty() else Color(String(Office80Tessera.reels()[id].color))
	var upright := Basis(Vector3.RIGHT, PI / 2.0)
	var parts: Array = [
		[Blocks.cylinder_mesh(Vector3(0.226 if not id.is_empty() else 0.17, 0.0125, 0.226 if not id.is_empty() else 0.17), "#2c1c14 r0.3"), Transform3D(upright, Vector3.ZERO)],
		[Shapes.lathe(PackedVector2Array([Vector2(0, -0.0085), Vector2(RADIUS, -0.0085), Vector2(RADIUS, -0.0065), Vector2(0, -0.0065)]), Blocks.material("#b9b4a4 r0.4"), 40), Transform3D(upright, Vector3.ZERO)],
		[Shapes.lathe(PackedVector2Array([Vector2(0.03, 0.006), Vector2(0.05, 0.006), Vector2(0.05, 0.0105), Vector2(0.034, 0.0125), Vector2(0.03, 0.0125), Vector2(0.026, 0.004), Vector2(0, 0.004)]), Blocks.material("#2a2522 r0.35")), Transform3D(upright, Vector3.ZERO)],
		[Shapes.lathe(PackedVector2Array([Vector2(RADIUS - 0.012, 0.0065), Vector2(RADIUS, 0.0065), Vector2(RADIUS, 0.0085), Vector2(RADIUS - 0.012, 0.0085)]), Blocks.material("#e4decb r0.35"), 40), Transform3D(upright, Vector3.ZERO)],
	]
	# Three broad spokes, so the tape shows and the turning can be seen.
	for spoke: int in 3:
		var edge := PackedVector2Array()
		var middle := PI / 2.0 + TAU * spoke / 3.0
		for i: int in 9:
			var angle := middle + deg_to_rad(-37.0 + 74.0 * i / 8.0)
			edge.append(Vector2(cos(angle), sin(angle)) * (RADIUS - 0.011))
		for i: int in 5:
			var angle := middle + deg_to_rad(30.0 - 60.0 * i / 4.0)
			edge.append(Vector2(cos(angle), sin(angle)) * 0.047)
		parts.append([Shapes.prism(edge, 0.002, Blocks.material("#e4decb r0.35")), Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0075))])
	if not id.is_empty():
		parts.append([Blocks.box_mesh(Vector3(0.092, 0.038, 0.0008), "#%s r0.6" % tint.to_html(false)), Transform3D(Basis.IDENTITY, Vector3(0, 0.082, 0.0088))])
		parts.append([Blocks.box_mesh(Vector3(0.084, 0.029, 0.0008), "#ece6d4 r0.9"), Transform3D(Basis.IDENTITY, Vector3(0, 0.082, 0.0094))])
	_meshes[id] = join(parts)
	return _meshes[id]


## One mesh from many, given as [mesh, place], with a surface for each material.
static func join(parts: Array) -> ArrayMesh:
	var tools: Dictionary[Material, SurfaceTool] = {}
	for one: Array in parts:
		var mesh := one[0] as Mesh
		var material := mesh.surface_get_material(0)
		if not tools.has(material):
			tools[material] = SurfaceTool.new()
			tools[material].set_material(material)
		tools[material].append_from(Shapes.loose(mesh), 0, one[1])
	var whole := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(whole)
	return whole
