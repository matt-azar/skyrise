class_name RestStopPostcards
extends Prop
## A wire rack of postcards of here, and what becomes of them.

const TITLES: Array[String] = ["the pumps", "the motel", "the pool", "the road"]

static var _pictures: Dictionary[int, StandardMaterial3D] = {}


static func picture_of(design: int) -> StandardMaterial3D:
	if not _pictures.has(design):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load("res://art/textures/reststop/postcards.jpg") as Texture2D
		made.uv1_scale = Vector3(0.5, 0.5, 1)
		made.uv1_offset = Vector3((design % 2) * 0.5, (design / 2) * 0.5, 0)
		made.roughness = 0.4
		_pictures[design] = made
	return _pictures[design]


static func make(design: int, words_ := "") -> Held:
	var card := Held.new(StringName("reststop_card:%d" % design), "Postcard of " + TITLES[design], Vector3(0.15, 0.01, 0.1))
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.15, 0.1)
	plane.material = picture_of(design)
	Blocks.add_mesh(card, "Front", plane, Vector3(0, 0.004, 0))
	Blocks.add_mesh(card, "Back", Blocks.box_mesh(Vector3(0.15, 0.002, 0.1), "#e8e4d6 r0.8"), Vector3(0, 0.002, 0))
	card.data["design"] = design
	card.data["words"] = words_
	card.pose = Transform3D(Basis.from_euler(Vector3(1.25, 0.15, 0)), Vector3(0.14, -0.15, -0.36))
	return card


func _ready() -> void:
	for design: int in 8:
		var which := design % 4
		var at := Vector3((which % 2 - 0.5) * 0.18, 1.42 - (which / 2) * 0.17 - (design / 4) * 0.36, 0.05)
		for layer: int in 3:
			var quad := QuadMesh.new()
			quad.size = Vector2(0.15, 0.1)
			quad.material = picture_of(which)
			part(quad, at + Vector3(0, 0.003 * layer, -0.005 * layer)).rotation.x = -0.12
		if design < 4:
			handle("Take a postcard of " + TITLES[which], Vector3(0.17, 0.13, 0.05), at, _take.bind(which))
		else:
			handle("Take a postcard of " + TITLES[which], Vector3(0.17, 0.13, 0.05), at, _take.bind(which))


func _take(player: Player, which: int) -> void:
	sound("page", Vector3(0, 1.3, 0), -10.0, 1.3)
	Hands.of(player).take(make(which))
