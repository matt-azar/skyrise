class_name HospitalPharmacy
## What the parts of Mr. Lindqvist's pharmacy share: his list of things, drawers and
## jars, in data/hospital/pharmacy.json, and the paper labels he puts on everything.

const DATA := "res://data/hospital/pharmacy.json"
## The glass, from left to right on the great wall, as the sky goes in the evening.
const GLASS: Array[Color] = [Color("d47a16"), Color("b80f26"), Color("6d2ab4"), Color("1b41d8"), Color("efe6d2")]
const GLASS_NAMES: Array[String] = ["amber", "ruby", "violet", "cobalt", "milk"]
const ROW_NAMES: Array[String] = ["STAYS", "FLOWS", "GOES"]
const INK := Color("26241f")
const WOOD := "#b27f4c r0.5" # Birch for things that move. The real material stays put in the world.
const BRASS := "#b58a3e r0.32 m0.85"
const PAPER := "#ece4cc r0.9"
const BLUE := "#17307f r0.4"

static var _data: Dictionary = {}
static var _things: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(DATA)
		for each: Dictionary in _data.things:
			_things[each.id] = each
	return _data


## {"id", "name", "color", "row", "shape", "card"}.
static func thing(id: String) -> Dictionary:
	data()
	return _things.get(id, {})


## How many letters a name has, which is how he puts pairs in order.
static func letters(name: String) -> int:
	return name.replace(" ", "").replace("'", "").length()


static func color_of(id: String) -> Color:
	return GLASS[int(thing(id).get("color", 0))]


## A stretch of drawers or jars: what a part of a medicine looks like.
static func part_color(part: String) -> Color:
	for jar: Dictionary in data().jars:
		if jar.part == part:
			return Color(String(jar.color))
	for drawer: Dictionary in data().drawers:
		if String(drawer.name).to_lower() == part:
			return Color(String(drawer.color))
	return Color("faf8f2")


static func is_wet(part: String) -> bool:
	for jar: Dictionary in data().jars:
		if jar.part == part:
			return part != "lanolin" # Wool fat is weighed.
	return false


## A name on two lines if it has two words or more.
static func broken(text: String) -> String:
	var words := text.split(" ")
	if words.size() < 2:
		return text
	var best := text
	var least := text.length()
	for i: int in range(1, words.size()):
		var above := " ".join(words.slice(0, i))
		var below := " ".join(words.slice(i))
		if maxi(above.length(), below.length()) < least:
			least = maxi(above.length(), below.length())
			best = above + "\n" + below
	return best


## One of his typed labels, a cobalt border on cream paper. The middle of its back is
## the origin and it faces +Z. Returns how large it is.
static func write_label(onto: Node3D, text: String, height := 0.011) -> Vector2:
	var font := Lettering.font("typed")
	var lines := text.split("\n")
	var wide := 0.0
	for line: String in lines:
		wide = maxf(wide, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x / 64.0 * height)
	var size := Vector2(wide + height * 1.7, lines.size() * height * 1.12 + height * 1.2)
	var layers: Array[Array] = [[size, BLUE, 0.0008], [size - Vector2.ONE * height * 0.3, PAPER, 0.0014], [size - Vector2.ONE * height * 0.5, BLUE, 0.0017], [size - Vector2.ONE * height * 0.62, PAPER, 0.002]]
	var whole := ArrayMesh.new()
	for paint: String in [BLUE, PAPER]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(Blocks.material(paint))
		for layer: Array in layers:
			if layer[1] == paint:
				var of: Vector2 = layer[0]
				tool.append_from(Shapes.loose(Blocks.box_mesh(Vector3(of.x, of.y, 0.0006), paint)), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0, layer[2])))
		tool.commit(whole)
	var sheet := MeshInstance3D.new()
	sheet.mesh = whole
	sheet.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	sheet.visibility_range_end = 9.0
	onto.add_child(sheet)
	var label := print_on(onto, text, height, Vector3(0, 0, 0.0028))
	label.visibility_range_end = 6.0
	return size


static func print_on(onto: Node3D, text: String, height: float, at: Vector3, font := "typed", color := INK) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = Lettering.font(font)
	label.font_size = 64
	label.pixel_size = height / 64.0
	label.outline_size = 0
	label.line_spacing = -8.0
	label.modulate = color
	label.position = at
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	onto.add_child(label)
	return label


## Joins still parts of one material into a mesh: [[mesh, where], ...] by paint.
static func joined(pieces: Dictionary) -> ArrayMesh:
	var whole := ArrayMesh.new()
	for paint: String in pieces:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(Blocks.material(paint))
		for piece: Array in pieces[paint]:
			var where: Transform3D = piece[1] if piece[1] is Transform3D else Transform3D(Basis.IDENTITY, piece[1] as Vector3)
			tool.append_from(_counted(piece[0] as Mesh), 0, where)
		tool.commit(whole)
	return whole


## A mesh whose corners are numbered. Those without numbers get lost among those with.
static func _counted(mesh: Mesh) -> LooseMesh:
	var surface := (Shapes.loose(mesh)._surfaces[0] as Array).duplicate()
	if surface[Mesh.ARRAY_INDEX] == null or (surface[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
		var count := PackedInt32Array()
		for i: int in (surface[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			count.append(i)
		surface[Mesh.ARRAY_INDEX] = count
	return LooseMesh.of(surface)


## The medicine that the visitor's chart asks for: {"id", "when"}. The latest test decides.
static func visitors_own(hospital: Hospital) -> String:
	var found := String(Hospital.patient("visitor").get("medicine", "peppermint"))
	if hospital != null:
		for test: String in hospital.chart():
			found = String((data().for_test as Dictionary).get(test, found))
	return found


## Makes a finished medicine the visitor's own: it can be drunk, and does something.
static func make_visitors(held: Held, id: String) -> void:
	held.data["visitor"] = true
	held.verb = {"lozenges": "Take one", "powders": "Take it in water", "ointment": "Rub it in", "drops": "Two drops"}.get(String(Hospital.medicine(id).get("form", "")), "Drink") as String
	held.on_use = func(player: Player) -> void:
		var wonder: Dictionary = (data().wonders as Dictionary)[id]
		Sounds.play(player, "greenhouse_sip", Vector3(0, 1.5, 0), -4.0)
		Sounds.play(player, "hospital_pharmacy_chord", Vector3(0, 1.5, 0), -8.0)
		Captions.say(player, wonder.line, 5.0)
		Hands.of(player).discard()
		var home: Node = Hospital.of(player)
		if home == null:
			home = player.get_parent()
		var old := home.get_node_or_null(^"Wonder")
		if old != null:
			home.remove_child(old)
			old.queue_free()
		home.add_child(HospitalPharmacyWonder.new(player, Color(String(wonder.color))))
