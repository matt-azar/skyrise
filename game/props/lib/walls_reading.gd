class_name LibWallsReading
extends PropStation
## A book held open before the eyes. Its pages are given as lists of blocks, and
## blocks marked "ink" come up out of the paper while the reader looks.
##
## Make one with `new()`, add it to the floor and call `hold`. It goes when it is
## shut. A block is {"text", "font", "size", "color", "center", "ink", "gap"}.

signal inked ## Everything there is to read is on the page.

const PAGE := Vector2(0.165, 0.232)
const PIXELS := Vector2i(1240, 872)
const MARGIN := 62
const AWAY := 0.37

var _sheet: SubViewport
var _book: Node3D
var _columns: Array[VBoxContainer] = []
var _inks: Array[Label] = []
var _writing: Tween
var _rest: Transform3D


func _init() -> void:
	super()
	collision_layer = 0
	name = "Reading"
	event_name = &"item_read"


func hold(by: Player, left: Array, right: Array, cloth := "#22355c") -> void:
	view = Marker3D.new()
	view.top_level = true
	add_child(view)
	view.global_transform = by.camera.global_transform
	_make_book(cloth)
	set_pages(left, right)
	use(by)
	Sounds.play(self, "page", Vector3.ZERO, -9.0, 0.9)
	_book.global_transform = view.global_transform * Transform3D(Basis.from_euler(Vector3(0.9, 0, 0)), Vector3(0, -0.3, -AWAY))
	_rest = view.global_transform * Transform3D(Basis.from_euler(Vector3(PI / 2.0 - 0.06, 0, 0)), Vector3(0, -0.008, -AWAY))
	var from := _book.global_transform
	create_tween().tween_method(func(part: float) -> void: _book.global_transform = from.interpolate_with(_rest, part), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Lays the two pages out anew. Ink that was there before does not fade in again.
func set_pages(left: Array, right: Array, reveal := true) -> void:
	if _writing != null:
		_writing.kill()
	_inks.clear()
	var pages: Array[Array] = [left, right]
	for i: int in 2:
		for old: Node in _columns[i].get_children():
			_columns[i].remove_child(old)
			old.queue_free()
		for block: Dictionary in pages[i]:
			_columns[i].add_child(_lay(block, reveal))
	_sheet.render_target_update_mode = SubViewport.UPDATE_ALWAYS if reveal and not _inks.is_empty() else SubViewport.UPDATE_ONCE
	if reveal and not _inks.is_empty():
		_reveal()


func _lay(block: Dictionary, reveal: bool) -> Control:
	if block.has("gap"):
		var space := Control.new()
		space.custom_minimum_size.y = float(block.gap)
		return space
	if block.has("line"):
		var rule := ColorRect.new()
		rule.color = Color(String(block.line))
		rule.custom_minimum_size = Vector2(0, 2)
		return rule
	var label := Label.new()
	label.text = block.text
	Lettering.apply(label, block.get("font", "serif"), block.get("size", 24), Color(String(block.get("color", "2a2622"))))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if block.get("center", false):
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_constant_override("line_spacing", int(block.get("spacing", 2)))
	if block.get("ink", false) and reveal:
		label.modulate.a = 0.0
		label.visible_ratio = 0.0
		_inks.append(label)
	return label


func _reveal() -> void:
	_writing = create_tween()
	_writing.tween_interval(1.1)
	for label: Label in _inks:
		var long := clampf(label.text.length() * 0.028, 0.8, 5.0)
		_writing.tween_property(label, ^"visible_ratio", 1.0, long)
		_writing.parallel().tween_property(label, ^"modulate:a", 1.0, long * 0.8)
		_writing.tween_interval(0.35)
	_writing.tween_callback(func() -> void:
		_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
		inked.emit())


## True if the words fit their pages, for tests.
func fits() -> bool:
	return _columns.all(func(column: VBoxContainer) -> bool: return column.get_combined_minimum_size().y <= PIXELS.y - MARGIN)


func words_on(page: int) -> String:
	var found := PackedStringArray()
	for node: Node in _columns[page].get_children():
		if node is Label:
			found.append((node as Label).text)
	return "\n".join(found)


func _make_book(cloth: String) -> void:
	_book = Node3D.new()
	_book.top_level = true
	add_child(_book)
	var pieces: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		pieces.append([Ironwork.box(Vector3(PAGE.x + 0.006, 0.003, PAGE.y + 0.01), 0.001, cloth + " r0.65"), Vector3(side * (PAGE.x / 2.0 + 0.004), -0.013, 0)])
		pieces.append([Ironwork.box(Vector3(PAGE.x - 0.001, 0.011, PAGE.y), 0.001, "#cdbf9b r0.95"), Vector3(side * PAGE.x / 2.0, -0.0062, 0)])
	pieces.append([Ironwork.box(Vector3(0.012, 0.004, PAGE.y + 0.01), 0.0, cloth + " r0.65"), Vector3(0, -0.0135, 0)])
	pieces.append([Ironwork.box(Vector3(0.006, 0.0008, 0.05), 0.0, "#22355c r0.7"), Vector3(0.004, -0.004, PAGE.y / 2.0 + 0.022)])
	var body := MeshInstance3D.new()
	body.mesh = Ironwork.join(pieces)
	_book.add_child(body)
	_sheet = SubViewport.new()
	_sheet.size = PIXELS
	_sheet.disable_3d = true
	add_child(_sheet)
	var paper := TextureRect.new()
	paper.texture = load("res://art/textures/moby_library/paper.jpg") as Texture2D
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.stretch_mode = TextureRect.STRETCH_SCALE
	paper.size = PIXELS
	_sheet.add_child(paper)
	var gutter := GradientTexture2D.new()
	gutter.gradient = Gradient.new()
	gutter.gradient.offsets = [0.0, 0.42, 0.5, 0.58, 1.0]
	gutter.gradient.colors = [Color(0.2, 0.13, 0.05, 0.12), Color(0, 0, 0, 0), Color(0.12, 0.07, 0.02, 0.5), Color(0, 0, 0, 0), Color(0.2, 0.13, 0.05, 0.12)]
	var fold := TextureRect.new()
	fold.texture = gutter
	fold.size = PIXELS
	fold.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sheet.add_child(fold)
	for side: int in 2:
		var column := VBoxContainer.new()
		column.position = Vector2(side * PIXELS.x / 2.0 + MARGIN, MARGIN * 0.9)
		column.size = Vector2(PIXELS.x / 2.0 - 2 * MARGIN, 0)
		column.add_theme_constant_override("separation", 8)
		_sheet.add_child(column)
		_columns.append(column)
	var plane := PlaneMesh.new()
	plane.size = Vector2(PAGE.x * 2.0, PAGE.y)
	var paint := StandardMaterial3D.new()
	paint.roughness = 0.85
	paint.albedo_texture = _sheet.get_texture()
	paint.emission_enabled = true
	paint.emission_texture = _sheet.get_texture()
	paint.emission_energy_multiplier = 0.3
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	plane.material = paint
	var pages := MeshInstance3D.new()
	pages.mesh = plane
	pages.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_book.add_child(pages)
	Blocks.light_from_probes(_book)



func _finish() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	Sounds.play(get_parent() as Node3D, "page", Vector3.ZERO, -14.0, 0.8)
	_book.hide()
	queue_free.call_deferred()
