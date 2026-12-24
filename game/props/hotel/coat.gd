class_name HotelCoat
## The coats in the cloakroom: their shape, and what is in their pockets.

const COLORS: Array[Color] = [Color("2a2c34"), Color("4a3a2c"), Color("5c5a54"), Color("3a1c22"), Color("20382f"), Color("7a6848"), Color("1c2438"), Color("6a4a3a")]

## Coats that only come for their ticket.
const KEPT: Dictionary[int, Dictionary] = {
	8: {"color": Color("a02a30"), "small": true, "lines": ["A child's coat. In the pocket, a mitten. Left."], "give": "token"},
	17: {"color": Color("6e7074"), "lines": ["It is your size."], "read": "hotel_ballroom/own_coat", "give": "key"},
	31: {"color": Color("15161c"), "lines": ["An evening coat, still warm."], "read": "hotel_ballroom/dance_card"},
	45: {"color": Color("1f5a4c"), "lines": ["A green coat that smells of coins."], "read": "hotel_ballroom/ivy_note"},
}

const POCKETS: Array[String] = [
	"Nothing. Not even lint.",
	"A theater stub for tonight. The seat number is worn off.",
	"Two peppermints.",
	"A train ticket, one way, not used.",
	"A pressed violet in a folded napkin.",
	"A button that matches none of the buttons.",
	"A receipt for this coat, dated next year.",
	"One glove.",
	"A matchbook from the Evenholm Bar. Every match is lit and put back.",
	"A shopping list: milk, string, a ladder.",
	"A dance card with no names on it.",
	"A pocket watch, stopped at the time it is now.",
	"Sand.",
	"A note: BACK IN FIVE MINUTES.",
	"Someone's hand has been here. The lining is warm.",
]

static var _mesh: ArrayMesh


static func is_kept(number: int) -> bool:
	return KEPT.has(number)


static func color_of(number: int) -> Color:
	return KEPT[number].color if KEPT.has(number) else COLORS[(number * 7 + number / 5) % COLORS.size()]


## A coat on a hanger. The origin is where the hook meets the rail, and it faces
## +Z. The cloth takes the color of its MultiMesh instance.
static func mesh() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var cloth := StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo = true
	cloth.vertex_color_is_srgb = true
	cloth.roughness = 0.92
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.append_from(Shapes.loose(Shapes.lathe(PackedVector2Array([Vector2(0.17, -1.14), Vector2(0.235, -1.16), Vector2(0.215, -0.8), Vector2(0.19, -0.56), Vector2(0.205, -0.32), Vector2(0.2, -0.19), Vector2(0.13, -0.12), Vector2(0.06, -0.09), Vector2(0.055, -0.06)]), null, 14, Vector2(1, 0.46))), 0, Transform3D.IDENTITY)
	for side: float in [-1.0, 1.0]:
		tool.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([Vector3(side * 0.15, -0.17, 0), Vector3(side * 0.215, -0.24, 0), Vector3(side * 0.25, -0.45, 0.015), Vector3(side * 0.245, -0.75, 0.035)]), 0.052, null, 8)), 0, Transform3D.IDENTITY)
		tool.append_from(Shapes.loose(Shapes.prism(PackedVector2Array([Vector2(side * 0.012, -0.5), Vector2(side * 0.105, -0.24), Vector2(side * 0.045, -0.09), Vector2(side * 0.02, -0.1)]), 0.012, null)), 0, Transform3D(Basis(Vector3.RIGHT, -0.04), Vector3(0, 0, 0.088)))
	tool.set_material(cloth)
	_mesh = tool.commit()
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([Vector3(0, -0.07, 0), Vector3(0, -0.02, 0), Vector3(0.018, 0.012, 0), Vector3(0, 0.026, 0), Vector3(-0.018, 0.01, 0)]), 0.004, null, 5)), 0, Transform3D.IDENTITY)
	for i: int in 3:
		tool.append_from(Shapes.loose(Shapes.sphere(Vector3(0.022, 0.022, 0.012), null, 8)), 0, Transform3D(Basis.IDENTITY, Vector3(0.012, -0.54 - i * 0.12, 0.094 + i * 0.004)))
	tool.set_material(Blocks.material("hotel_brass"))
	tool.commit(_mesh)
	return _mesh


## One coat by itself.
static func hang(number: int, parent: Node3D) -> MultiMeshInstance3D:
	var coat := MultiMeshInstance3D.new()
	coat.multimesh = MultiMesh.new()
	coat.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	coat.multimesh.use_colors = true
	coat.multimesh.mesh = mesh()
	coat.multimesh.instance_count = 1
	coat.multimesh.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * (0.68 if KEPT.get(number, {}).get("small", false) else 1.0)), Vector3.ZERO))
	coat.multimesh.set_instance_color(0, color_of(number))
	coat.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(coat)
	return coat


static func make_ticket(number: int) -> Held:
	var ticket := Held.new(StringName("coat_ticket:%d" % number), "Coat ticket %d" % number, Vector3(0.05, 0.01, 0.09))
	draw_ticket(ticket, number)
	ticket.pose = Transform3D(Basis.from_euler(Vector3(1.1, 0.2, 0)), Vector3(0.17, -0.17, -0.36))
	return ticket


static func draw_ticket(parent: Node3D, number: int) -> void:
	Blocks.add_mesh(parent, "Paper", Blocks.box_mesh(Vector3(0.05, 0.0015, 0.09), "#d9a441 r0.8"), Vector3(0, 0.001, 0))
	for line: Array in [[str(number), 60, 0.0], ["THE EVENHOLM", 10, -0.03], ["COATS", 13, 0.03]]:
		var label := Label3D.new()
		label.text = line[0]
		label.font = Lettering.font("deco")
		label.font_size = int(line[1]) * 2
		label.pixel_size = 0.00025
		label.outline_size = 0
		label.modulate = Color("3a2010")
		label.position = Vector3(0, 0.003, line[2])
		label.rotation.x = -PI / 2.0
		parent.add_child(label)


## Something small out of a pocket, to carry.
static func make_find(which: String) -> Held:
	if which == "key":
		return Hotel.make_key("2508")
	var token := Held.new(&"arcade_token", "Arcade token", Vector3(0.03, 0.006, 0.03))
	Blocks.add_mesh(token, "Disc", Blocks.cylinder_mesh(Vector3(0.03, 0.003, 0.03), "hotel_gold"), Vector3(0, 0.0015, 0))
	token.verb = "Look closer"
	token.pose = Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(0.14, -0.13, -0.3))
	token.on_use = func(player: Player) -> void: Captions.say(player, "Good for one play. LEVEL 12. Someone scratched IVY WAS FIRST on the back.")
	return token
