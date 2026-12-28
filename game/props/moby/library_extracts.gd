class_name MobyLibraryExtracts
extends Prop
## The Sub-Sub-Librarian's eighty extracts, one on each card, in sixteen drawers.
## The words are the novel's own.

const COLUMNS := 4
const ROWS := 4
const EACH := 5
const SIZE := Vector3(0.36, 0.2, 0.36)
const OPEN := 0.27
const FRONT := 0.235
const PIXELS := Vector2i(1200, 780)
const HINT := "[A] [D]  Next card      [W] [S]  Next drawer      [Esc]  Shut the drawer"

static var _cards: PackedStringArray = []
static var _face: ArrayMesh

var card := 0

var _drawers: Array[Node3D] = []
var _fronts: MultiMesh
var _station: PropStation
var _sheet: SubViewport
var _words: RichTextLabel
var _corner: Label
var _paper: MeshInstance3D
var _held: Node3D


func _ready() -> void:
	remember()
	var labels: Array = MobyLibraryShapes.words().extract_drawers
	_fronts = MultiMesh.new() # All sixteen in one, or they would take most of the room's drawing.
	_fronts.transform_format = MultiMesh.TRANSFORM_3D
	_fronts.mesh = _front()
	_fronts.instance_count = COLUMNS * ROWS
	var all := MultiMeshInstance3D.new()
	all.multimesh = _fronts
	all.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(all)
	for i: int in COLUMNS * ROWS:
		var drawer := pivot(_home(i))
		_fronts.set_instance_transform(i, drawer.transform)
		var label := words(labels[i], 0.021, Vector3(0, 0.042, 0.0135), Color("33291c"), "serif_bold", drawer)
		label.shaded = true
		label.pixel_size = minf(label.pixel_size, 0.24 / label.font.get_string_size(labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x)
		label.visibility_range_end = 4.0
		handle("Open " + String(labels[i]), Vector3(SIZE.x, SIZE.y, 0.05), Vector3(0, 0, 0.02), func(player: Player) -> void:
			card = i * EACH
			_station.use(player), drawer)
		_drawers.append(drawer)
	_sheet = SubViewport.new()
	_sheet.size = PIXELS
	_sheet.disable_3d = true
	_sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	SecondView.start_dark(_sheet)
	add_child(_sheet)
	_make_sheet()
	_held = pivot(Vector3.ZERO)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.36, 0.234)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = _sheet.get_texture()
	paint.roughness = 0.9
	paint.emission_enabled = true
	paint.emission_texture = _sheet.get_texture()
	paint.emission_energy_multiplier = 0.25
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = paint
	_paper = part(quad, Vector3.ZERO, _held)
	_held.hide()
	_station = station("Read the extracts", HINT, Vector3(1.6, 0.1, 0.4), Vector3(0, 1.17, 0.03), Vector3(0, 1.5, 1.05), Vector3(0, 1.35, 0.5))
	_station.field_of_view = 42.0
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_on_pressed)


## Every card, in the book's order, with the source on its last line.
static func cards() -> PackedStringArray:
	if not _cards.is_empty():
		return _cards
	var left_out: Array = MobyLibraryShapes.words().extracts_left_out
	var source := RegEx.create_from_string("(—|\\n)\\s*[“”]*_[^—]*$")
	var all := PackedStringArray()
	var text := ""
	for paragraph: String in MobyLibraryPages.paragraphs(1).slice(3):
		text += ("\n" if not text.is_empty() else "") + paragraph
		if source.search(paragraph) != null or "MONTAIGNE" in paragraph:
			all.append(text)
			text = ""
	for i: int in all.size():
		if not left_out.any(func(out: Variant) -> bool: return int(out) == i):
			_cards.append(all[i])
	return _cards


func capture() -> Variant:
	return card


func restore(state: Variant) -> void:
	card = clampi(int(state), 0, COLUMNS * ROWS * EACH - 1)


func _home(i: int) -> Vector3:
	return Vector3((i % COLUMNS - 1.5) * (SIZE.x + 0.03), 0.98 - (i / COLUMNS) * (SIZE.y + 0.028), FRONT)


func _begin() -> void:
	_pull(card / EACH, true)
	_show_card()


func _end() -> void:
	_held.hide()
	_pull(card / EACH, false)


func _pull(i: int, out: bool) -> void:
	if not is_inside_tree():
		return
	sound("moby_library_drawer", _home(i), -8.0, randf_range(0.95, 1.06) * (1.0 if out else 1.1))
	var slide := func(z: float) -> void:
		_drawers[i].position.z = z
		_fronts.set_instance_transform(i, _drawers[i].transform)
	create_tween().tween_method(slide, _drawers[i].position.z, FRONT + (OPEN if out else 0.0), 0.32).set_trans(Tween.TRANS_SINE)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right", true) or event.is_action_pressed(&"fire"):
		flip(1)
	elif event.is_action_pressed(&"left", true):
		flip(-1)
	elif event.is_action_pressed(&"forward"):
		flip(-EACH)
	elif event.is_action_pressed(&"back"):
		flip(EACH)


func flip(by: int) -> void:
	var before := card / EACH
	card = wrapi(card + by, 0, COLUMNS * ROWS * EACH)
	if absi(by) == EACH:
		card = card / EACH * EACH
	if card / EACH != before:
		_pull(before, false)
		_pull(card / EACH, true)
	sound("moby_library_card", _held.position, -8.0, randf_range(0.94, 1.08))
	_show_card()


func _show_card() -> void:
	var home := _home(card / EACH)
	var all := cards()
	_corner.text = "%d" % (card + 1)
	var text := all[card] if card < all.size() else "\n\n\n_Kept for the reader._"
	_words.text = _marked(text)
	var size := 58
	var plain := text.replace("_", "")
	while size > 26 and Lettering.font("serif").get_multiline_string_size(plain, HORIZONTAL_ALIGNMENT_LEFT, _words.size.x, size).y * 1.12 > _words.size.y:
		size -= 2
	for name_of: StringName in [&"normal_font_size", &"italics_font_size"]:
		_words.add_theme_font_size_override(name_of, size)
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	# The card comes up out of its own drawer to the same place before the eyes.
	var up := Vector3(0, 1.4, 0.68)
	_held.show()
	_held.position = Vector3(home.x, home.y, home.z + 0.12).lerp(up, 0.75)
	_held.rotation = Vector3(-0.22, 0, randf_range(-0.012, 0.012))
	create_tween().tween_property(_held, "position", up, 0.18).set_trans(Tween.TRANS_SINE)


## The novel marks italics with _lines_.
static func _marked(text: String) -> String:
	var parts := text.split("_")
	var marked := ""
	for i: int in parts.size():
		marked += parts[i].replace("[", "[lb]") if i % 2 == 0 else "[i]" + parts[i].replace("[", "[lb]") + "[/i]"
	var dash := marked.rfind("—[i]")
	if dash > 0 and not marked.substr(dash - 1, 1) == "\n": # The source goes on its own line.
		marked = marked.left(dash).strip_edges() + "\n[p align=right]" + marked.substr(dash) + "[/p]"
	return marked


func _make_sheet() -> void:
	var back := ColorRect.new()
	back.color = Color("e8dcbc")
	back.size = PIXELS
	_sheet.add_child(back)
	var lines := Control.new()
	lines.size = PIXELS
	lines.draw.connect(func() -> void:
		lines.draw_line(Vector2(0, 104), Vector2(PIXELS.x, 104), Color("a8493a"), 3.0)
		lines.draw_circle(Vector2(PIXELS.x / 2.0, PIXELS.y - 42.0), 17.0, Color("4a3524")))
	_sheet.add_child(lines)
	_corner = Label.new()
	_corner.position = Vector2(PIXELS.x - 260, 24)
	_corner.size = Vector2(200, 60)
	_corner.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Lettering.apply(_corner, "hand", 52, Color("3a4a66"))
	_sheet.add_child(_corner)
	var head := Label.new()
	head.text = "Whale, extracts on the"
	head.position = Vector2(70, 24)
	Lettering.apply(head, "hand", 52, Color("3a4a66"))
	_sheet.add_child(head)
	_words = RichTextLabel.new()
	_words.bbcode_enabled = true
	_words.scroll_active = false
	_words.position = Vector2(70, 128)
	_words.size = Vector2(PIXELS.x - 140, PIXELS.y - 210)
	_words.add_theme_font_override(&"normal_font", Lettering.font("serif"))
	_words.add_theme_font_override(&"italics_font", Lettering.font("serif_italic"))
	_words.add_theme_color_override(&"default_color", Color("2a2018"))
	_sheet.add_child(_words)


## The same mesh for every drawer, cards and all, so they are drawn together.
static func _front() -> Mesh:
	if _face == null:
		_face = Ironwork.join([
			[Ironwork.box(Vector3(SIZE.x, SIZE.y, 0.022), 0.004, "#5b3f28 r0.55"), Vector3.ZERO],
			[Ironwork.box(Vector3(SIZE.x - 0.03, 0.012, 0.32), 0.0, "#5b3f28 r0.55"), Vector3(0, -0.075, -0.17)],
			[Ironwork.box(Vector3(0.01, 0.1, 0.32), 0.0, "#5b3f28 r0.55"), Vector3(-SIZE.x / 2.0 + 0.02, -0.03, -0.17)],
			[Ironwork.box(Vector3(0.01, 0.1, 0.32), 0.0, "#5b3f28 r0.55"), Vector3(SIZE.x / 2.0 - 0.02, -0.03, -0.17)],
			[Ironwork.box(Vector3(SIZE.x - 0.06, 0.125, 0.28), 0.0, "#e6dabb r0.9"), Vector3(0, -0.005, -0.165)],
			[Ironwork.box(Vector3(0.27, 0.05, 0.004), 0.0, "#9a7a3e r0.4 m0.85"), Vector3(0, 0.042, 0.011)],
			[Ironwork.box(Vector3(0.256, 0.038, 0.002), 0.0, "#e6dabb r0.9"), Vector3(0, 0.042, 0.0122)],
			[Ironwork.spun([Vector2(0, 0), Vector2(0.008, 0), Vector2(0.008, 0.012), Vector2(0.018, 0.02), Vector2(0.018, 0.028), Vector2(0.008, 0.036), Vector2(0, 0.037)] as Array[Vector2], "#ddd2b8 r0.4", 14), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, -0.04, 0.01))],
		])
	return _face
