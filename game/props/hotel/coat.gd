class_name HotelCoat
## The coats in the cloakroom: their shape, and what is in their pockets.

const COLORS: Array[Color] = [Color("2a2c34"), Color("4a3a2c"), Color("5c5a54"), Color("3a1c22"), Color("20382f"), Color("7a6848"), Color("1c2438"), Color("6a4a3a")]

## Coats that are kept behind the counter until their ticket is handed in.
const KEPT: Dictionary[int, Dictionary] = {
	8: {"color": Color("a02a30"), "small": true, "lines": ["A child's coat. There is a mitten in one pocket."], "give": "token"},
	17: {"color": Color("6e7074"), "lines": ["A gray overcoat with a note in the outside pocket."], "read": "hotel_ballroom/own_coat", "give": "key"},
	31: {"color": Color("15161c"), "lines": ["An evening coat with a dance card in the pocket."], "read": "hotel_ballroom/dance_card"},
	45: {"color": Color("1f5a4c"), "lines": ["A green coat. There is a folded note in the pocket."], "read": "hotel_ballroom/bus_note"},
}

const POCKETS: Array[String] = [
	"The pockets are empty.",
	"A theater ticket stub.",
	"Two peppermints.",
	"An unused train ticket to Albany.",
	"A pressed violet in a folded napkin.",
	"A spare button.",
	"A dry cleaning receipt for $1.40.",
	"One glove.",
	"A matchbook from the Evenholm Bar. Two are left.",
	"A shopping list: milk, string, light bulbs.",
	"A blank dance card.",
	"A pocket watch that has stopped.",
	"Some sand.",
	"A roll of mints, half finished.",
	"A pair of reading glasses.",
]

static var _mesh: ArrayMesh
## Which of its surfaces are cloth.
static var _cloth: Array[bool] = []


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
	cloth.roughness = 0.92
	var file := (load("res://art/models/clothes_overcoat/clothes_overcoat.gltf") as PackedScene).instantiate()
	_mesh = (file.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh as ArrayMesh
	file.free()
	for i: int in _mesh.get_surface_count():
		_cloth.append(_mesh.surface_get_material(i).resource_name == "cloth")
		_mesh.surface_set_material(i, cloth if _cloth[i] else Blocks.material("hotel_brass"))
	return _mesh


## One coat of any color, for other props that hang one up.
static func dressed(parent: Node3D, color: Color) -> MeshInstance3D:
	var coat := MeshInstance3D.new()
	coat.mesh = mesh()
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = color
	cloth.vertex_color_use_as_albedo = true
	cloth.roughness = 0.92
	for i: int in coat.mesh.get_surface_count():
		if _cloth[i]:
			coat.set_surface_override_material(i, cloth)
	coat.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(coat)
	return coat


## One coat by itself.
static func hang(number: int, parent: Node3D) -> MultiMeshInstance3D:
	var coat := MultiMeshInstance3D.new()
	coat.multimesh = MultiMesh.new()
	coat.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	coat.multimesh.use_colors = true
	coat.multimesh.mesh = mesh()
	coat.multimesh.instance_count = 1
	coat.multimesh.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * (0.68 if KEPT.get(number, {}).get("small", false) else 1.0)), Vector3.ZERO))
	coat.multimesh.set_instance_color(0, color_of(number).srgb_to_linear())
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
	token.on_use = func(player: Player) -> void: Captions.say(player, "It says: Good for one play. Level 12.")
	return token
