class_name ShopPrint
## Draws a picture or a page once and keeps it as a texture that stays sharp and
## calm from far away. Signs, cards and postcards use it.

static var _queue := 0
## Kept, because letters turn into blocks if their font is let go too soon.
static var _fonts: Dictionary[String, Font] = {}


## A printed material, lit a little from inside so words can be read. It is
## blank for a few frames, until its page has been drawn.
static func paper(glow := 0.15, roughness := 0.7) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.roughness = roughness
	made.emission_enabled = glow > 0.0
	made.emission_energy_multiplier = 0.0
	made.set_meta(&"glow", glow)
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return made


## Draws `page` at its size in dots and puts it on `material`.
static func onto(material: StandardMaterial3D, page: Control, home: Node) -> void:
	if DisplayServer.get_name() == "headless":
		page.free()
		return
	var sheet := SubViewport.new()
	sheet.size = Vector2i(page.size)
	sheet.disable_3d = true
	sheet.transparent_bg = true
	sheet.msaa_2d = Viewport.MSAA_4X
	sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	sheet.add_child(page)
	home.add_child(sheet)
	# One a frame, so a room full of signs does not stop the game.
	var turn := _queue
	_queue += 1
	for i: int in turn + 1:
		await RenderingServer.frame_post_draw
	_queue -= 1
	if not is_instance_valid(sheet) or not sheet.is_inside_tree():
		return
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(sheet) or not sheet.is_inside_tree():
		return
	var image := sheet.get_texture().get_image()
	sheet.queue_free()
	if image == null or image.is_empty():
		return
	image.generate_mipmaps()
	var picture := ImageTexture.create_from_image(image)
	material.albedo_texture = picture
	if material.emission_enabled:
		material.emission_texture = picture
		material.emission_energy_multiplier = float(material.get_meta(&"glow"))


static func font(id: String) -> Font:
	if not _fonts.has(id):
		_fonts[id] = Lettering.font(id)
	return _fonts[id]


## A page whose drawing is done by `draw`, which gets the page itself.
static func page(size: Vector2, back: Color, draw: Callable) -> Control:
	var made := ColorRect.new()
	made.color = back
	made.size = size
	made.draw.connect(func() -> void: draw.call(made))
	return made


## Words on a page. `at` is the top left corner, or the top middle if `center`.
static func write(on: CanvasItem, text: String, at: Vector2, points: int, color: Color, typeface := "sign", center := false, width := -1.0) -> float:
	var face := font(typeface)
	var align := HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	if width <= 0.0:
		var long := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
		on.draw_string(face, at + Vector2(-long / 2.0 if center else 0.0, face.get_ascent(points)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, color)
		return face.get_height(points)
	var from := at - Vector2(width / 2.0 if center else 0.0, 0)
	on.draw_multiline_string(face, from + Vector2(0, face.get_ascent(points)), text, align, width, points, -1, color)
	return face.get_multiline_string_size(text, align, width, points).y
