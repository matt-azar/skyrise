class_name ShelfBook
extends Magazine
## A book standing on a shelf. It is held and turned like a magazine, but its
## words are in data/office_machines.json and its pages are plain print.

const THICK := 0.036
const HELD_HEIGHT := 1.42
const LEAN := deg_to_rad(74)
## Standing with its spine toward the reader.
const STANDING := Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0))

const PRINT := 44 # Larger than a letter's, so a page looks full.

var _book_data: Dictionary = {}
var _boards: Node3D


func _ready() -> void:
	for book: Dictionary in OfficeItems.data().books:
		if book.id == issue:
			_book_data = book
	data = {"title": _book_data.title, "pages": _book_data.pages}
	prompt = "Read " + String(_book_data.title)
	hint = "[A] [D]  Turn pages      [Esc]  Put it back"
	spread = clampi(int(Save.section("stations").get(station_key(), 0)), 0, spreads() - 1)
	Blocks.add_shape(self, "Shape", Vector3(THICK + 0.012, PAGE.y, PAGE.x + 0.02), Vector3.ZERO)
	_closed = Node3D.new()
	add_child(_closed)
	var cloth := String(_book_data.color)
	OfficeItems.add(_closed, OfficeItems.merge([
		[Blocks.rounded_mesh(Vector3(THICK, PAGE.y, PAGE.x), 0.004, cloth), Transform3D.IDENTITY],
		[Blocks.box_mesh(Vector3(THICK - 0.008, 0.001, PAGE.x - 0.012), "#e8dfc8 r0.9"), OfficeItems.at(0, PAGE.y / 2.0 + 0.0002, -0.004)],
		[Blocks.box_mesh(Vector3(THICK * 0.9, 0.004, 0.001), "#c8a050 r0.4 m0.6"), OfficeItems.at(0, PAGE.y / 2.0 - 0.03, PAGE.x / 2.0)],
		[Blocks.box_mesh(Vector3(THICK * 0.9, 0.004, 0.001), "#c8a050 r0.4 m0.6"), OfficeItems.at(0, -PAGE.y / 2.0 + 0.03, PAGE.x / 2.0)],
	]))
	var spine := Label3D.new()
	spine.text = _book_data.title
	spine.font = Lettering.font("serif_bold")
	spine.font_size = 48
	spine.pixel_size = 0.014 / 48.0
	spine.outline_size = 0
	spine.modulate = Color("ecd9a0")
	spine.rotation = Vector3(0, 0, -PI / 2.0)
	spine.position.z = PAGE.x / 2.0 + 0.0012
	spine.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_closed.add_child(spine)
	view = Marker3D.new()
	add_child(view)


func _begin() -> void:
	if _book == null: # Made when first opened, since most never are.
		_build_book()
		_add_boards()
		Blocks.light_from_probes(_book)
	super()


func _finish() -> void:
	_boards.hide()
	super()


func _settle() -> void:
	super()
	_boards.show()


## The covers behind an open book, and the shadow where its pages meet.
func _add_boards() -> void:
	_boards = Node3D.new()
	_boards.hide()
	_book.add_child(_boards)
	OfficeItems.add(_boards, Blocks.rounded_mesh(Vector3(PAGE.x * 2.0 + 0.014, 0.004, PAGE.y + 0.012), 0.0018, String(_book_data.color)), OfficeItems.at(0, -0.009, 0))
	OfficeItems.add(_boards, Blocks.box_mesh(Vector3(PAGE.x * 2.0 - 0.002, 0.005, PAGE.y - 0.002), "#e0d6bd r0.9"), OfficeItems.at(0, -0.0045, 0))
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.46, 0.5, 0.54, 1.0])
	fade.colors = PackedColorArray([Color(0.12, 0.08, 0.04, 0.0), Color(0.12, 0.08, 0.04, 0.3), Color(0.12, 0.08, 0.04, 0.6), Color(0.12, 0.08, 0.04, 0.3), Color(0.12, 0.08, 0.04, 0.0)])
	var shade := GradientTexture1D.new()
	shade.gradient = fade
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = shade
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var strip := PlaneMesh.new()
	strip.size = Vector2(0.07, PAGE.y)
	strip.material = paint
	OfficeItems.add(_boards, strip, OfficeItems.at(0, 0.0008, 0))


## One page as a document, in a book's larger print.
static func printed(blocks: Array) -> Dictionary:
	var page: Array = blocks.duplicate(true)
	for block: Dictionary in page:
		if block.has("text") and not block.has("points"):
			block["points"] = PRINT
	return {"style": "letter", "size": [PAGE.x, PAGE.y], "pages": [page]}


func _held_pose() -> Transform3D:
	var up := HELD_HEIGHT - position.y
	return Transform3D(Basis(Vector3.RIGHT, LEAN), Vector3(-position.x * 0.4, up, 0.42))


func _lift(amount: float) -> void:
	var shelf := Transform3D(STANDING, Vector3(0, 0, PAGE.x / 2.0))
	# Straight out first, clear of its neighbors, and then up.
	var out := shelf.translated(Vector3(0, 0, 0.24))
	if amount < 0.4:
		_book.transform = shelf.interpolate_with(out, amount / 0.4)
	else:
		_book.transform = out.interpolate_with(_held_pose(), (amount - 0.4) / 0.6)


func _put_down() -> void:
	_book.hide()
	_closed.show()
	enabled = true
	for page: int in _sheets.keys():
		_sheets[page].queue_free()
	_sheets.clear()
	for sheet: MeshInstance3D in [_left, _right, _front, _back]:
		var paper := (sheet.mesh as PlaneMesh).material as StandardMaterial3D
		paper.albedo_texture = null
		paper.emission_texture = null


func _picture(page: int) -> ViewportTexture:
	if not _sheets.has(page):
		var words: Dictionary = {"style": "letter", "size": [PAGE.x, PAGE.y]}
		if page == COVER:
			words["paper"] = String(_book_data.color).left(7)
			words["accent"] = "ecd9a0"
			words["ink"] = "ecd9a0"
			words["pages"] = [[{"gap": 180}, {"title": _book_data.title, "center": true}, {"line": true}, {"text": _book_data.by, "center": true}]]
		else:
			words = printed(_book_data.pages[page])
		var sheet := SubViewport.new()
		sheet.size = DocumentPage.pixels(words)
		sheet.disable_3d = true
		sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(sheet)
		sheet.add_child(DocumentPage.new(words, 0))
		_sheets[page] = sheet
	return _sheets[page].get_texture()
