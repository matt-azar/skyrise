extends Prop
## A wall of books, drawn all at once. Any of them can be taken down and opened
## somewhere in the middle.

const BAYS := 11
const BAY := 1.2
const SHELVES := 6
const CLOTH: Array[String] = ["1f4a34", "2a3f2c", "5c2018", "6e3a1c", "8a6a3a", "b09a6a", "2b2420", "3a2c44", "24384a", "7a2f20"]
const BOOKS: Array[Array] = [
	["The Weight of Glass", "\"Plate glass weighs about 13 pounds per square foot at one inch thick. A large window needs four men to lift it.\""],
	["Vertical Etiquette", "\"In an elevator, let the people inside get out before you step in. Stand to the side if you are riding to a high floor.\""],
	["A Short History of Lobbies", "\"The first hotel lobbies had no chairs. Owners added them in the 1850s, when guests complained of standing.\""],
	["Wind Loads, Vol. II", "\"At the 84th floor, allow for a movement of 14 inches in a strong wind.\""],
	["The Night Porter's Almanac", "\"October. Drain the outside taps before the first frost. Order salt for the front steps.\""],
	["Collected Letters of C. Hale", "\"I enclose the drawings for the stairs. The bridge can be left out if the money is short.\""],
	["Birds of the Upper Floors", "\"Peregrine falcons nest on ledges above the fortieth floor. The young leave the nest in June.\""],
	["Travertine and Its Uses", "\"Keep vinegar and lemon away from the stone. Both leave a dull mark that has to be polished out.\""],
	["Dante, in Longfellow's Translation", "\"Midway upon the journey of our life I found myself within a forest dark, for the straightforward pathway had been lost.\""],
]

var _next := 0


func _ready() -> void:
	var chance := RandomNumberGenerator.new()
	chance.seed = 23
	var places: Array[Transform3D] = []
	var tints: PackedColorArray = []
	for bay: int in BAYS:
		for shelf: int in SHELVES:
			var x := -BAYS * BAY / 2.0 + bay * BAY + 0.04
			var end := x + BAY - 0.09 - (chance.randf_range(0.0, 0.35) if chance.randf() < 0.4 else 0.0)
			var tint := Color(CLOTH[chance.randi() % CLOTH.size()])
			var tall := chance.randf_range(0.24, 0.34)
			while x < end:
				if chance.randf() < 0.3: # A new author, or a new set.
					tint = Color(CLOTH[chance.randi() % CLOTH.size()])
					tall = chance.randf_range(0.22, 0.36)
				var thick := chance.randf_range(0.022, 0.055)
				var size := Vector3(thick * 0.94, tall * chance.randf_range(0.96, 1.0), chance.randf_range(0.2, 0.24))
				var lean := 0.12 if x + thick >= end and end < bay * BAY else 0.0
				places.append(Transform3D(Basis(Vector3.BACK, lean) * Basis.from_scale(size), Vector3(x + thick / 2.0, 0.151 + shelf * 0.45 + size.y / 2.0, 0.02)))
				tints.append(tint.lightened(chance.randf_range(0.0, 0.08)))
				x += thick
	var cloth := StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo = true
	cloth.vertex_color_is_srgb = true
	cloth.roughness = 0.75
	var mesh := _book(cloth)
	var books := MultiMesh.new()
	books.transform_format = MultiMesh.TRANSFORM_3D
	books.use_colors = true
	books.mesh = mesh
	books.instance_count = places.size()
	for i: int in places.size():
		books.set_instance_transform(i, places[i])
		books.set_instance_color(i, tints[i])
	var node := MultiMeshInstance3D.new()
	node.name = "Books"
	node.multimesh = books
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	handle("Take a book", Vector3(BAYS * BAY, 2.2, 0.08), Vector3(0, 1.4, 0.18), _take).name = "Shelves"


## One book in a box of 1 by 1 by 1, its round spine to +Z: covers in the color of each copy, and paper and gilt lines of their own.
func _book(cloth: Material) -> ArrayMesh:
	var tools: Array[SurfaceTool] = []
	for material: Material in [cloth, Blocks.material("#e2d8bc r0.9"), Blocks.material("#c8a254 r0.4 m0.6")]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(material)
		tools.append(tool)
	var spine: Array[Vector2] = [] # Across, and forward
	for i: int in 5:
		var turn := lerpf(-1.25, 1.25, i / 4.0)
		spine.append(Vector2(sin(turn) / sin(1.25) * 0.5, 0.43 + 0.07 * (cos(turn) - cos(1.25)) / (1.0 - cos(1.25))))
	for i: int in 4:
		var a := spine[i]
		var b := spine[i + 1]
		_side(tools[0], a, b, -0.5, 0.5, a.x * 1.6, b.x * 1.6)
		for low: float in [-0.36, 0.3]:
			var out := Vector2(0, 0.004)
			_side(tools[2], a + out, b + out, low, low + 0.022, a.x * 1.6, b.x * 1.6)
		_flat(tools[0], [Vector3(a.x, 0.5, a.y), Vector3(b.x, 0.5, b.y), Vector3(b.x, 0.5, 0.4), Vector3(a.x, 0.5, 0.4)])
	for side: float in [-1.0, 1.0]:
		var outside := Vector2(side * 0.5, 0.43)
		_side(tools[0], outside if side > 0.0 else Vector2(outside.x, -0.5), Vector2(outside.x, -0.5) if side > 0.0 else outside, -0.5, 0.5, side * 9.0, side * 9.0)
		_flat(tools[0], [Vector3(side * 0.5, 0.5, 0.4), Vector3(side * 0.4, 0.5, 0.4), Vector3(side * 0.4, 0.5, -0.5), Vector3(side * 0.5, 0.5, -0.5)])
	_flat(tools[1], [Vector3(-0.4, 0.475, 0.4), Vector3(0.4, 0.475, 0.4), Vector3(0.4, 0.475, -0.5), Vector3(-0.4, 0.475, -0.5)])
	var made := ArrayMesh.new()
	for tool: SurfaceTool in tools:
		tool.index()
		tool.commit(made)
	return made


## An upright strip from a to b, across and forward, that faces the side it leans to.
func _side(tool: SurfaceTool, a: Vector2, b: Vector2, low: float, high: float, lean_a: float, lean_b: float) -> void:
	var facing: Array[Vector3] = [Vector3(lean_a, 0, 1).normalized(), Vector3(lean_b, 0, 1).normalized()]
	for corner: int in [0, 2, 1, 0, 3, 2]: # Low a, low b, high b, high a
		var at := b if corner == 1 or corner == 2 else a
		tool.set_color(Color.WHITE)
		tool.set_normal(facing[1 if corner == 1 or corner == 2 else 0])
		tool.add_vertex(Vector3(at.x, high if corner >= 2 else low, at.y))


## A level face, seen from above.
func _flat(tool: SurfaceTool, corners: Array[Vector3]) -> void:
	var is_right := (corners[2] - corners[0]).cross(corners[1] - corners[0]).y > 0.0
	for corner: int in [0, 1, 2, 0, 2, 3] if is_right else [0, 2, 1, 0, 3, 2]:
		tool.set_color(Color.WHITE)
		tool.set_normal(Vector3.UP)
		tool.add_vertex(corners[corner])


func _take(player: Player) -> void:
	var words_in: Array = BOOKS[_next % BOOKS.size()]
	var book := Held.new(&"library_book", words_in[0], Vector3(0.16, 0.035, 0.23))
	var paint := "#%s r0.7" % CLOTH[_next * 3 % CLOTH.size()]
	_next += 1
	rounded(Vector3(0.16, 0.034, 0.23), 0.004, Vector3(0, 0.017, 0), paint, book)
	box(Vector3(0.152, 0.026, 0.222), Vector3(0.006, 0.017, 0), "#e6dcc2 r0.9", book)
	var title := words(words_in[0], 0.017, Vector3(0, 0.0352, -0.03), Color("e0c078"), "serif_bold", book)
	title.rotation.x = -PI / 2.0
	title.width = 0.13 / title.pixel_size
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	book.verb = "Open"
	book.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, "page", Vector3(0, -0.1, -0.3), -8.0)
		Captions.say(by, words_in[1], 7.0)
	book.pose = Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3(0.17, -0.2, -0.42))
	sound("page", Vector3(0, 1.4, 0.2), -10.0, 0.8)
	Hands.of(player).take(book)
