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


## The closed book itself: boards, a rounded back, the edges of the leaves with a ribbon,
## and words on the back and the front. Some are in cloth, some have a leather back and
## corners, and some raised bands with a label between them.
static func build(about: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.name = "Book"
	var measure := LibBooks.size(about) # Width, height, thickness.
	var wide := measure.x
	var tall := measure.y
	var thick := measure.z
	var color := LibBooks.cloth(about)
	var style := absi(String(about.get("id", about.get("title", ""))).hash()) % 3 if thick > 0.014 and not about.has("paper") else 0 # Marbled boards have a plain cloth back.
	var cloth := "#%s r%s" % [color.to_html(false), "0.75" if style < 2 else "0.5"]
	var hide := color.darkened(0.42) if color.get_luminance() > 0.05 else color.lightened(0.16)
	var leather := cloth if style != 1 else "#%s r0.5" % hide.to_html(false)
	var is_dark := color.get_luminance() < 0.4
	var gilt := "#c39a4a r0.4 m0.7" if is_dark or style == 1 else "#2a2018 r0.7"
	var left := -wide / 2.0
	var out := minf(thick * 0.24, 0.0065) # How far the back is rounded.
	var pieces: Array[Array] = [
		[Ironwork.box(Vector3(wide, 0.003, tall), 0.0, cloth), Vector3(0, 0.0015, 0)],
		[Ironwork.box(Vector3(wide, 0.003, tall), 0.0, cloth), Vector3(0, thick - 0.0015, 0)],
		[_back_mesh(thick, out, tall, leather), Vector3(left, 0, 0)],
		[Ironwork.box(Vector3(wide - 0.006, thick - 0.006, tall - 0.008), 0.0, "#d6c9a6 r0.95"), Vector3(-0.001, thick / 2.0, 0)],
	]
	# Leaves that don't lie quite even, and the ribbon.
	for i: int in 3:
		var at := lerpf(0.004, thick - 0.004, (i + 0.7) / 3.4)
		pieces.append([Ironwork.box(Vector3(wide - 0.0054, 0.0005, tall - 0.0074), 0.0, "#a89a78 r0.95"), Vector3(-0.001, at, 0)])
	pieces.append([Ironwork.box(Vector3(0.005, 0.0009, 0.022), 0.0, "#2b4a8c r0.7"), Vector3(left + wide * 0.16, thick * 0.55, tall / 2.0 + 0.007)])
	if style == 1: # Leather over the hinge and the corners.
		for y: float in [0.0, thick]:
			var way := -1.0 if y == 0.0 else 1.0
			pieces.append([Ironwork.box(Vector3(wide * 0.17, 0.0008, tall + 0.0006), 0.0, leather), Vector3(left + wide * 0.085, y + way * 0.0003, 0)])
			for end: float in [-1.0, 1.0]:
				var corner := wide * 0.2
				var flat := Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(-corner, 0), Vector2(0, corner)]), 0.0008, Blocks.material(leather))
				var turned := Basis(Vector3.RIGHT, Vector3(0, 0, -end), Vector3(0, end, 0))
				pieces.append([flat, Transform3D(turned, Vector3(wide / 2.0 + 0.0003, y + way * 0.0003, end * (tall / 2.0 + 0.0003)))])
	# The back: lines of gold for cloth, raised bands for leather.
	var bands: Array = [-0.42, -0.4, 0.36, 0.42] if style == 0 else [-0.4, -0.16, 0.16, 0.34]
	for band: float in bands:
		if style > 0:
			pieces.append([_back_mesh(thick, out + 0.0016, 0.0042, leather), Vector3(left, 0, tall * band)])
			for side: float in [-1.0, 1.0]:
				pieces.append([_back_mesh(thick, out + 0.0003, 0.0007, gilt), Vector3(left, 0, tall * band + side * 0.0036)])
		else:
			pieces.append([_back_mesh(thick, out + 0.0003, 0.0014, gilt), Vector3(left, 0, tall * band)])
	if style > 0: # A label of another leather behind the title.
		pieces.append([_back_mesh(thick, out + 0.0004, tall * 0.29, "#5a1f1a r0.5" if color.r < color.b * 1.3 else "#1f2a3a r0.5"), Vector3(left, 0, 0)])
	# A frame of gold on the front.
	if style != 1:
		var inset := wide * 0.075
		var x := wide / 2.0 - inset
		var z := tall / 2.0 - inset
		for step: float in [0.0, 0.0035]:
			var line := 0.0011 if step == 0.0 else 0.0005
			for side: float in [-1.0, 1.0]:
				pieces.append([Ironwork.box(Vector3((x - step) * 2.0 + line, 0.0005, line), 0.0, gilt), Vector3(0, thick, side * (z - step))])
				pieces.append([Ironwork.box(Vector3(line, 0.0005, (z - step) * 2.0), 0.0, gilt), Vector3(side * (x - step), thick, 0)])
	var body := MeshInstance3D.new()
	body.mesh = Ironwork.join(pieces)
	body.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(body)
	var gold := Color("d9b566")
	var ink := gold if is_dark else Color("2a2018")
	var crown := left - out - 0.0009
	var words := String(about.get("title", ""))
	var back := _words(words.get_slice(":", 0).get_slice(";", 0), minf(thick * 0.42, 0.013), tall * (0.7 if style == 0 else 0.27), gold if style > 0 else ink)
	back.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3(crown, thick / 2.0, -tall * 0.02 if style == 0 else 0.0))
	root.add_child(back)
	var mark := _words(String(about.get("mark", "")), minf(thick * 0.3, 0.008), thick * 0.8, gold if style > 0 else ink)
	mark.transform = Transform3D(Basis(Vector3(0, 1, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)), Vector3(crown, thick / 2.0, tall * (0.39 if style == 0 else 0.25)))
	root.add_child(mark)
	var front := _words(words, 0.013 if words.length() < 40 else 0.0095, wide * 0.72, ink, 0.75)
	front.autowrap_mode = TextServer.AUTOWRAP_WORD
	front.width = wide * 0.72 / front.pixel_size
	front.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(wide * (0.03 if style == 1 else 0.0), thick + 0.0009, -tall * 0.2))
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


## A rounded piece of the back, `along` long, bulging out toward -X.
static func _back_mesh(thick: float, out: float, along: float, material: String) -> Mesh:
	var outline: PackedVector2Array = [Vector2(0.003, 0.0)]
	for i: int in 9:
		var turn := PI * i / 8.0
		outline.append(Vector2(-sin(turn) * out, thick / 2.0 - cos(turn) * thick / 2.0))
	outline.append(Vector2(0.003, thick))
	return Shapes.prism(outline, along, Blocks.material(material))


static func _words(text: String, height: float, room: float, color: Color, least := 0.3) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font = Lettering.font("serif_bold")
	label.font_size = 48
	label.outline_size = 0
	label.pixel_size = height / 34.0
	var long := label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x * label.pixel_size
	if long > room and room < 0.2: # Smaller, to fit the back.
		label.pixel_size *= maxf(room / long, least)
	label.modulate = color
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.visibility_range_end = 5.0
	return label
