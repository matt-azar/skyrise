class_name LullCellarWine
## Bottles of wine, all invented, from data/jazz_club/cellar.json. A dusty bottle has a
## label painted by tools/jazz_club/cellar.py.

const ID := &"jazz_wine"
const SHEET := "res://art/textures/jazz_cellar/wine_labels.webp"
const COLUMNS := 4
const ROWS := 2
const LABEL_LOW := 0.045
const LABEL_HIGH := 0.145

static var _paper: StandardMaterial3D


static func all() -> Array:
	return Building.read_json("res://data/jazz_club/cellar.json").wines


static func title(which: int) -> String:
	var wine: Dictionary = all()[which]
	return "%s, %s" % [wine.name, wine.year]


## A standing bottle, its label toward +Z.
static func build(on: Node3D, which: int) -> void:
	var wine: Dictionary = all()[which]
	var weld := BowlingAssembly.new()
	weld.lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.0375, 0.006), Vector2(0.0375, 0.175), Vector2(0.03, 0.205), Vector2(0.0155, 0.228), Vector2(0.0138, 0.285), Vector2(0.0165, 0.287), Vector2(0.0155, 0.297), Vector2(0, 0.298)], Vector3.ZERO, String(wine.glass) + " r0.22", Vector3.ZERO, 18)
	weld.lathe([Vector2(0.0145, 0.245), Vector2(0.0168, 0.246), Vector2(0.0176, 0.298), Vector2(0, 0.3)], Vector3.ZERO, String(wine.seal) + " r0.4", Vector3.ZERO, 14)
	Blocks.add_mesh(on, "Bottle", weld.build(), Vector3.ZERO)
	Blocks.add_mesh(on, "Label", _label(which), Vector3.ZERO)


## A strip of paper around the front of the bottle.
static func _label(which: int) -> ArrayMesh:
	if _paper == null:
		_paper = StandardMaterial3D.new()
		_paper.albedo_texture = load(SHEET) as Texture2D
		_paper.roughness = 0.9
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cell := Vector2(which % COLUMNS, which / COLUMNS)
	const STEPS := 10
	for i: int in STEPS + 1:
		var u := float(i) / STEPS
		var a := (u - 0.5) * 2.1
		for v: int in 2:
			tool.set_normal(Vector3(sin(a), 0, cos(a)))
			tool.set_uv(Vector2((cell.x + u) / COLUMNS, (cell.y + v) / ROWS))
			tool.add_vertex(Vector3(sin(a) * 0.0381, lerpf(LABEL_HIGH, LABEL_LOW, v), cos(a) * 0.0381))
	for i: int in STEPS:
		for corner: int in [0, 2, 1, 2, 3, 1]:
			tool.add_index(i * 2 + corner)
	tool.set_material(_paper)
	return tool.commit()


static func held(which: int) -> Held:
	var wine: Dictionary = all()[which]
	var item := Held.new(StringName("%s:%d" % [ID, which]), title(which), Vector3(0.08, 0.3, 0.08))
	item.data = {"wine": which}
	build(item, which)
	item.pose = Transform3D(Basis.from_euler(Vector3(0.12, 0, 0.06)), Vector3(0.16, -0.31, -0.42))
	item.verb = "Read the label"
	item.on_use = func(player: Player) -> void: Captions.say(player, String(wine.label), 5.0)
	return item
