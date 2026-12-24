class_name LibVolume
extends Held
## A real book, to carry, open and lay down. `LibVolume.make(id, self)` makes one.
## Lying on a table its origin is the middle of its underside, face up, with the
## head of the page toward -Z.

const GROUP := &"lib_volumes" ## Every copy that is off its shelf.

var book_id := ""
var entry: Dictionary = {}


static func make(id: String, from: Node = null) -> LibVolume:
	var volume := LibVolume.new()
	volume._set_up(id, LibBooks.entry(id, from))
	return volume


## True if a book is off its shelf: somebody holds it, it lies somewhere, or it is on loan.
static func is_out(id: String, from: Node) -> bool:
	for volume: Node in from.get_tree().get_nodes_in_group(GROUP):
		if (volume as LibVolume).book_id == id and not volume.is_queued_for_deletion():
			return true
	var library := Lanthorn.of(from)
	return library != null and id in (library.memory.get("borrowed", {}) as Dictionary)


func _set_up(id_of_book: String, about: Dictionary) -> void:
	book_id = id_of_book
	entry = about
	id = StringName("book:" + id_of_book)
	title = String(about.get("title", "A book"))
	verb = "Read"
	mass = 0.6
	var measure := LibBooks.size(about)
	size = Vector3(measure.x, measure.z, measure.y)
	pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(52), deg_to_rad(-12), 0)), Vector3(0.2, -0.27, -0.48))
	on_use = func(player: Player) -> void: LibReader.open(player, book_id)
	add_child(build(about))


func _enter_tree() -> void:
	add_to_group(GROUP)


func _exit_tree() -> void:
	# Back on its shelf, unless it only changed hands.
	var tree := get_tree()
	(func() -> void: tree.call_group(&"lib_cases", &"refresh")).call_deferred()


## Turns a book from lying face up to standing with its back toward +Z.
static func on_shelf(measure: Vector3) -> Transform3D:
	# The spine is on the left of a book that lies face up.
	var turned := Basis(Vector3.FORWARD, Vector3.RIGHT, Vector3.DOWN)
	return Transform3D(turned, Vector3(-measure.z / 2.0, measure.y / 2.0, -measure.x / 2.0))


## The closed book itself: boards, a rounded back with bands, leaves, and words on the
## back and the front.
static func build(about: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Book"
	var measure := LibBooks.size(about) # Width, height, thickness.
	var cloth := "#%s r0.65" % LibBooks.cloth(about).to_html(false)
	var pieces: Array[Array] = [
		[Ironwork.box(Vector3(measure.x, 0.003, measure.y), 0.0, cloth), Vector3(0, 0.0015, 0)],
		[Ironwork.box(Vector3(measure.x, 0.003, measure.y), 0.0, cloth), Vector3(0, measure.z - 0.0015, 0)],
		[Ironwork.box(Vector3(0.004, measure.z, measure.y), 0.0015, cloth), Vector3(-measure.x / 2.0 - 0.001, measure.z / 2.0, 0)],
	]
	for band: float in [-0.36, -0.12, 0.2, 0.38]:
		pieces.append([Ironwork.box(Vector3(0.0022, measure.z * 0.98, 0.0025), 0.0, "#c39a4a r0.4 m0.7"), Vector3(-measure.x / 2.0 - 0.0024, measure.z / 2.0, measure.y * band)])
	pieces.append([Ironwork.box(Vector3(measure.x - 0.006, measure.z - 0.006, measure.y - 0.008), 0.0, "#d6c9a6 r0.95"), Vector3(-0.001, measure.z / 2.0, 0)])
	var body := MeshInstance3D.new()
	body.mesh = Ironwork.join(pieces)
	body.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(body)
	var gilt := Color("d9b566") if LibBooks.cloth(about).get_luminance() < 0.4 else Color("2a2018")
	var back := _words(String(about.get("title", "")), minf(measure.z * 0.42, 0.013), measure.y * 0.52, gilt)
	back.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3(-measure.x / 2.0 - 0.0038, measure.z / 2.0, measure.y * 0.04))
	root.add_child(back)
	var mark := _words(String(about.get("mark", "")), minf(measure.z * 0.3, 0.008), measure.z * 0.9, gilt)
	mark.transform = Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)), Vector3(-measure.x / 2.0 - 0.0038, measure.z / 2.0, measure.y * 0.45))
	root.add_child(mark)
	var front := _words(String(about.get("title", "")), 0.013, measure.x * 0.82, gilt)
	front.autowrap_mode = TextServer.AUTOWRAP_WORD
	front.width = measure.x * 0.8 / front.pixel_size
	front.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, measure.z + 0.0006, -measure.y * 0.2))
	root.add_child(front)
	if about.has("paper"):
		_quarter(root, front, measure, LibBinderyPaper.of(String(about.paper)))
	return root


## Boards covered in marbled paper up to the cloth of the back, with the title on a label.
static func _quarter(root: Node3D, front: Label3D, measure: Vector3, paint: Material) -> void:
	var strip := measure.x * 0.24 # Of cloth.
	for side: float in [1.0, -1.0]:
		var quad := PlaneMesh.new()
		quad.size = Vector2(measure.x - strip, measure.y)
		quad.material = paint
		var sheet := MeshInstance3D.new()
		sheet.mesh = quad
		sheet.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		sheet.transform = Transform3D(Basis(Vector3.BACK, 0.0 if side > 0.0 else PI), Vector3(strip / 2.0, measure.z + 0.0004 if side > 0.0 else -0.0004, 0))
		root.add_child(sheet)
	front.width = measure.x * 0.6 / front.pixel_size
	front.position.x = strip / 2.0
	front.modulate = Color("2a2018")
	front.position.y = measure.z + 0.0012
	var lines := ceili(front.font.get_string_size(front.text, HORIZONTAL_ALIGNMENT_LEFT, -1, front.font_size).x / front.width)
	var label := Ironwork.box(Vector3(measure.x * 0.66, 0.0006, 0.014 + lines * 0.0185), 0.0, "#e4d9bd r0.9")
	var patch := MeshInstance3D.new()
	patch.mesh = label
	patch.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	patch.position = Vector3(strip / 2.0, measure.z + 0.0007, front.position.z)
	root.add_child(patch)


static func _words(text: String, height: float, room: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = Lettering.font("serif_bold")
	label.font_size = 48
	label.outline_size = 0
	label.pixel_size = height / 34.0
	var long := label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x * label.pixel_size
	if long > room and room < 0.2: # Smaller, to fit the back.
		label.pixel_size *= maxf(room / long, 0.45)
	label.modulate = color
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.visibility_range_end = 5.0
	return label
