class_name LullCellarBottle
## A bottle of the player's gin and its label. `about` is {"name", "color": the ink,
## "botanicals", "words", "proof", "picture"}. The bar can stand one on its shelf:
##   shelf.add_child(LullCellarBottle.make(club.memory.cellar.bottle))
## The origin is the middle of its underside, and the label faces +Z.

const ID := &"jazz_gin"
const LABEL := Vector2(0.074, 0.112)
const PICTURES: Array[String] = ["moon", "cat", "hat", "trumpet", "key", "sprig", "telephone", "elevator"]
const SHEET := "res://art/textures/jazz_cellar/pictures.png"
const PAPER := "#ece2c8 r0.9"
const HIGH := 0.265


static func make(about: Dictionary) -> Node3D:
	var made := Node3D.new()
	var ink := String(about.get("color", ""))
	var weld := BowlingAssembly.new()
	var wax := ink if not ink.is_empty() else "#a8855c"
	weld.cylinder(0.0115, 0.02, Vector3(0, 0.249, 0), "#a8855c r0.9", Vector3.ZERO, 12)
	if not ink.is_empty():
		weld.lathe([Vector2(0.0155, 0.226), Vector2(0.0165, 0.24), Vector2(0.0155, 0.259), Vector2(0.012, 0.264), Vector2(0, HIGH)], Vector3.ZERO, wax + " r0.35", Vector3.ZERO, 14)
	Blocks.add_mesh(made, "Cork", weld.build(), Vector3.ZERO)
	Blocks.add_mesh(made, "Gin", Blocks.rounded_mesh(Vector3(0.076, 0.15, 0.076), 0.01, "#dfe9ea r0.05 a0.28"), Vector3(0, 0.083, 0))
	Blocks.add_mesh(made, "Glass", Blocks.rounded_mesh(Vector3(0.088, 0.18, 0.088), 0.014, "#b9d3cf r0.04 a0.3"), Vector3(0, 0.09, 0))
	Blocks.add_mesh(made, "Neck", Shapes.lathe(PackedVector2Array([Vector2(0.036, 0.172), Vector2(0.03, 0.188), Vector2(0.0165, 0.2), Vector2(0.0145, 0.24), Vector2(0.0175, 0.242), Vector2(0.0175, 0.252), Vector2(0.013, 0.253)]), Blocks.material("#b9d3cf r0.04 a0.3"), 16), Vector3.ZERO)
	if not String(about.get("name", "")).is_empty():
		var stuck := label(about)
		stuck.position = Vector3(0, 0.088, 0.0447)
		made.add_child(stuck)
	return made


## The label by itself, facing +Z with its middle at the origin.
static func label(about: Dictionary) -> Node3D:
	var made := Node3D.new()
	var ink := Color(String(about.get("color", "#18203f")))
	Blocks.add_mesh(made, "Paper", Blocks.box_mesh(Vector3(LABEL.x, LABEL.y, 0.0006), PAPER), Vector3.ZERO)
	var weld := BowlingAssembly.new()
	var paint := "#" + ink.to_html(false) + " r0.8"
	for inset: Vector2 in [Vector2(0.003, 0.0011), Vector2(0.0052, 0.0005)]:
		var wide := LABEL.x - inset.x * 2.0
		var tall := LABEL.y - inset.x * 2.0
		for side: float in [-1.0, 1.0]:
			weld.box(Vector3(wide, inset.y, 0.0002), Vector3(0, side * tall / 2.0, 0.0004), paint)
			weld.box(Vector3(inset.y, tall, 0.0002), Vector3(side * wide / 2.0, 0, 0.0004), paint)
	weld.box(Vector3(0.05, 0.0006, 0.0002), Vector3(0, -0.037, 0.0004), paint)
	Blocks.add_mesh(made, "Rules", weld.build(), Vector3.ZERO)
	_line(made, String(about.get("name", "")), "deco", 0.0135, 0.037, ink)
	_line(made, "GIN", "deco", 0.0125, -0.03, ink)
	_line(made, "%d PROOF" % int(about.get("proof", LullCellarGin.GIN_PROOF)), "serif_bold", 0.0052, -0.0425, ink)
	_line(made, "MADE BY HAND ON 44", "serif", 0.0042, -0.0485, ink)
	var picture := PICTURES.find(String(about.get("picture", PICTURES[0])))
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * 0.048
	sheet.material = _stamp(maxi(picture, 0), ink)
	Blocks.add_mesh(made, "Picture", sheet, Vector3(0, 0.0045, 0.0006))
	return made


## Something to carry. F tastes it.
static func held(about: Dictionary) -> Held:
	var named := not String(about.get("name", "")).is_empty()
	var item := Held.new(ID, String(about.name) if named else "Bottle of new gin", Vector3(0.09, HIGH, 0.09))
	item.data = about.duplicate(true)
	item.add_child(make(about))
	item.pose = Transform3D(Basis.from_euler(Vector3(0.12, -0.2, 0.0)), Vector3(0.2, -0.33, -0.46))
	item.verb = "Taste it"
	item.on_use = func(player: Player) -> void:
		Sounds.play(player.camera, "bowling_bar_sip", Vector3(0, -0.1, -0.3), -10.0)
		Captions.say(player, String(item.data.words), 6.0)
	return item


static func _line(on: Node3D, text: String, font: String, height: float, y: float, ink: Color) -> void:
	var face := Lettering.font(font)
	var wide := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * height / 64.0
	var line := Label3D.new()
	line.text = text
	line.font = face
	line.font_size = 64
	line.pixel_size = height / 64.0 * minf(1.0, (LABEL.x - 0.014) / maxf(wide, 0.001))
	line.outline_size = 0
	line.modulate = ink
	line.position = Vector3(0, y, 0.0007)
	line.double_sided = false
	line.visibility_range_end = 6.0
	line.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	on.add_child(RomeStreet.paint(line))


static func _stamp(which: int, ink: Color) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_texture = load(SHEET) as Texture2D
	made.albedo_color = ink
	made.roughness = 0.8
	made.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	made.alpha_scissor_threshold = 0.45
	made.uv1_scale = Vector3(0.25, 0.5, 1)
	made.uv1_offset = Vector3((which % 4) * 0.25, (which / 4) * 0.5, 0)
	return made
