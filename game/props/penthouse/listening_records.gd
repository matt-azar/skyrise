class_name PenthouseRecords
## The records of the listening room: what they are, and how a sleeve and a disc
## look. The pictures come from tools/assets/penthouse_listening.py.

const MUSIC := "res://art/music/penthouse/"
const ART := "res://art/textures/pent_records/"
const RACK := &"penthouse_record_rack"
const PLAYER := &"penthouse_record_player"
const CABINET := &"penthouse_record_cabinet"
const SIDE := 0.31
const HELD := "record"

## In the order of the pictures. `rpm` is the speed each was cut at.
const RECORDS: Array[Dictionary] = [
	{"id": "flaxen_hair", "title": "The Girl with the Flaxen Hair", "rpm": 78},
	{"id": "arabesque", "title": "First Arabesque", "rpm": 78},
	{"id": "sarabande", "title": "Sarabande", "rpm": 78},
	{"id": "reverie", "title": "Reverie", "rpm": 78},
	{"id": "mazurka", "title": "Mazurka", "rpm": 78},
	{"id": "all_alone", "title": "All Alone", "rpm": 78},
	{"id": "tin_roof", "title": "Tin Roof Blues", "rpm": 78},
	{"id": "dinner_for_two", "title": "Dinner for Two", "rpm": 78},
	{"id": "the_room", "title": "the unlabeled record", "rpm": 33},
]

static var _papers: Dictionary[String, StandardMaterial3D] = {}


static func number(id: String) -> int:
	for i: int in RECORDS.size():
		if RECORDS[i].id == id:
			return i
	return -1


static func find(id: String) -> Dictionary:
	return RECORDS[number(id)]


static func music(id: String) -> AudioStreamOggVorbis:
	return load(MUSIC + id + ".ogg") as AudioStreamOggVorbis


## A sleeve lying on its back: cover up, top edge toward -Z.
static func sleeve(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Sleeve"
	var card := MeshInstance3D.new()
	card.mesh = Blocks.box_mesh(Vector3(SIDE, 0.006, SIDE), "#a89a7c r0.8")
	root.add_child(card)
	for side: String in ["fronts", "backs"]:
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * SIDE
		quad.material = _paper(side, number(id))
		var face := MeshInstance3D.new()
		face.mesh = quad
		face.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.0036, 0))
		if side == "backs":
			face.transform = Transform3D(Basis(Vector3.BACK, PI)) * face.transform
		root.add_child(face)
	Blocks.light_from_probes(root)
	return root


## A disc lying flat, its hole at the origin.
static func disc(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Disc"
	var bands: Array[Array] = [[0.127, "#0b0b0c r0.32"], [0.121, "#101012 r0.16"], [0.088, "#0b0b0c r0.34"], [0.085, "#111113 r0.18"], [0.055, "#0b0b0c r0.3"]]
	for i: int in bands.size():
		var band := MeshInstance3D.new()
		band.mesh = Shapes.lathe(PackedVector2Array([Vector2(bands[i][0], 0), Vector2(bands[i][0], 0.0022 + i * 0.0002),
				Vector2(0, 0.0022 + i * 0.0002)]), Blocks.material(bands[i][1]), 40)
		root.add_child(band)
	var label := MeshInstance3D.new()
	label.mesh = _round_label(0.043, _paper("labels", number(id)))
	label.position.y = 0.0036
	root.add_child(label)
	Blocks.light_from_probes(root)
	return root


static func held(id: String) -> Held:
	var record := find(id)
	var item := Held.new(StringName(HELD + ":" + id), String(record.title), Vector3(SIDE, 0.012, SIDE))
	var card := sleeve(id)
	card.position.y = 0.006
	item.add_child(card)
	item.pose = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(80)) * Basis(Vector3.UP, deg_to_rad(7)), Vector3(0.25, -0.17, -0.58))
	item.mass = 0.25
	item.verb = "Turn over"
	item.on_use = func(by: Player) -> void:
		var over := not bool(item.data.get("over", false))
		item.data["over"] = over
		Sounds.play(by.camera, "page", Vector3(0, -0.1, -0.3), -14.0, 0.8)
		card.create_tween().tween_property(card, "rotation:z", PI if over else 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	return item


## The record the player carries, or "".
static func carried(from: Node) -> String:
	var item := Hands.carried(from)
	return String(item.id).get_slice(":", 1) if item != null and String(item.id).begins_with(HELD + ":") else ""


## Lets a prop tell whether the player is close enough to bother with prompts.
static func is_near(to: Node3D, reach := 4.0) -> bool:
	var player := to.get_tree().get_first_node_in_group(&"player") as Node3D
	return player != null and player.global_position.distance_to(to.global_position) < reach


static func _paper(sheet: String, cell: int) -> StandardMaterial3D:
	var key := "%s %d" % [sheet, cell]
	if not _papers.has(key):
		var paper := StandardMaterial3D.new()
		paper.albedo_texture = load(ART + sheet + ".jpg")
		paper.uv1_scale = Vector3(1.0 / 3.0, 1.0 / 3.0, 1.0)
		paper.uv1_offset = Vector3(cell % 3 / 3.0, cell / 3 / 3.0, 0.0)
		paper.roughness = 0.62
		paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_papers[key] = paper
	return _papers[key]


static func _round_label(radius: float, material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	for i: int in 28:
		for angle: float in [-1.0, TAU * i / 28.0, TAU * (i + 1) / 28.0]:
			var at := Vector2.ZERO if angle < 0.0 else Vector2.from_angle(angle)
			tool.set_normal(Vector3.UP)
			tool.set_uv(at * 0.485 + Vector2(0.5, 0.5))
			tool.add_vertex(Vector3(at.x, 0, at.y) * radius)
	return tool.commit()
