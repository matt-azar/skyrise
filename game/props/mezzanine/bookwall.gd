extends Prop
## A wall of books, drawn all at once. Any of them can be taken down and opened
## somewhere in the middle.

const BAYS := 11
const BAY := 1.2
const SHELVES := 6
const CLOTH: Array[String] = ["1f4a34", "2a3f2c", "5c2018", "6e3a1c", "8a6a3a", "b09a6a", "2b2420", "3a2c44", "24384a", "7a2f20"]
const BOOKS: Array[Array] = [
	["The Weight of Glass", "\"...and so a wall was found that carried nothing, though it had been leaned on for years.\""],
	["Vertical Etiquette", "\"Face the doors. Do not speak to the person behind you. Do not count.\""],
	["A Short History of Lobbies", "\"A room built for leaving is seldom looked at.\""],
	["Wind Loads, Vol. II", "\"At the 84th floor the building may be expected to move. Occupants should not.\""],
	["The Night Porter's Almanac", "\"October. Sweep. Lock up. Leave one light for whoever it is.\""],
	["Collected Letters of C. Hale", "\"I have drawn it from memory, which is odd, as it is not built yet.\""],
	["Birds of the Upper Floors", "\"No sightings.\""],
	["Travertine and Its Uses", "\"Keep it from vinegar and from grief; both leave a mark.\""],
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
	var mesh := BoxMesh.new()
	mesh.material = cloth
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
