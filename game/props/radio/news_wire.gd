class_name RadioNews
## Shared pieces of the newsroom: its data, and the pages people carry out of it.

## Newsroom things that the scanner's sixth channel may remark on. Each has
## room_says(), which gives a key of "room" in the data or "".
const WATCHED := &"radio_news_watched"
const PAPER := "#ece2c6 r0.85"
const INK := Color("2a2420")
const RED := Color("a03a24")
const SHEET := Vector2(0.2, 0.25)
const COLUMNS := 27

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = RadioAir.data("news")
	return _data


## Bulletin `n` counts from 1. It can be read here, or at the microphone.
static func bulletin(n: int) -> Held:
	var facts: Dictionary = data().bulletins[n - 1]
	var held := page("bulletin:%d" % n, "Bulletin: " + String(facts.slug).to_lower(), String(facts.slug), Voice.text_of(facts.line), "THE NIGHT WIRE   NO. %d" % n)
	held.data["line"] = String(facts.line)
	return held


## A sheet of paper with words on it. Give its data a "line" to have it read aloud.
static func page(id: String, title: String, head: String, text: String, foot := "") -> Held:
	var held := Held.new(StringName(id), title, Vector3(SHEET.x, 0.01, SHEET.y))
	held.mass = 0.05
	held.pose = Transform3D(Basis(Vector3.UP, -0.16) * Basis(Vector3.RIGHT, 1.24), Vector3(0.17, -0.15, -0.4))
	held.data = {"text": text}
	var mesh := BoxMesh.new()
	mesh.size = Vector3(SHEET.x, 0.0012, SHEET.y)
	mesh.material = Blocks.material(PAPER)
	var paper := MeshInstance3D.new()
	paper.mesh = mesh
	paper.position.y = 0.001
	held.add_child(paper)
	var top := -SHEET.y / 2.0 + 0.018
	if not head.is_empty():
		_print(held, head, 0.017, Vector3(0, 0.002, top), RED)
		top += 0.028
	_print(held, text, 0.0125, Vector3(0, 0.002, top), INK)
	if not foot.is_empty():
		_print(held, foot, 0.008, Vector3(0, 0.002, SHEET.y / 2.0 - 0.02), Color("6a6050"))
	held.verb = "Read"
	held.on_use = func(player: Player) -> void: read_aloud(held, player)
	return held


## Reads a page in the player's own voice, or just shows words nobody recorded.
static func read_aloud(held: Held, player: Player) -> void:
	Sounds.play(player.camera, "page", Vector3(0, -0.1, -0.3), -14.0)
	var line := String(held.data.get("line", ""))
	if line.is_empty():
		Captions.say(player, String(held.data.text))
		return
	var voice := player.camera.get_node_or_null(^"ReadingVoice") as Voice
	if voice == null:
		voice = Voice.add_to(player.camera, Vector3(0, -0.05, -0.1), -4.0)
		voice.name = "ReadingVoice"
	voice.speak(line)


## Words cut into rows of at most `width` letters.
static func rows(text: String, width := COLUMNS) -> PackedStringArray:
	var found := PackedStringArray()
	var row := ""
	for word: String in text.split(" ", false):
		if not row.is_empty() and row.length() + 1 + word.length() > width:
			found.append(row)
			row = ""
		row += word if row.is_empty() else " " + word
	if not row.is_empty():
		found.append(row)
	return found


## A sheet of paper of `width` that follows a path, printed side forward.
static func ribbon(path: PackedVector3Array, width: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := Blocks.material(PAPER).duplicate() as StandardMaterial3D
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(material)
	var across := Vector3(width / 2.0, 0, 0)
	for i: int in path.size() - 1:
		var out := Vector3.RIGHT.cross(path[i + 1] - path[i]).normalized()
		for corner: Vector3 in [path[i] - across, path[i + 1] - across, path[i + 1] + across,
				path[i] - across, path[i + 1] + across, path[i] + across]:
			tool.set_normal(out)
			tool.add_vertex(corner)
	return tool.commit()


## Letters `row` meters apart from line to line, for paper that machines print on.
static func lettering(parent: Node3D, row: float, at: Vector3, color := INK) -> Label3D:
	var label := Label3D.new()
	var font := Lettering.font("typed")
	label.font = font
	label.font_size = 40
	label.outline_size = 0
	label.modulate = color
	label.pixel_size = row / font.get_height(40)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.position = at
	parent.add_child(label)
	return label


static func _print(held: Held, text: String, height: float, at: Vector3, color: Color) -> void:
	var label := Label3D.new()
	label.font = Lettering.font("typed")
	label.font_size = 48
	label.outline_size = 0
	label.pixel_size = height / 48.0
	label.width = (SHEET.x - 0.026) / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.text = text
	label.modulate = color
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.position = at + Vector3(0.015 - SHEET.x / 2.0, 0, 0)
	label.rotation.x = -PI / 2.0
	held.add_child(label)
