class_name ManagerSheet
extends SubViewport
## A flat face drawn by hand: a dial, a chart, a page. It is drawn once, and
## again only when `redraw` is called.

var _page := Control.new()
var _paint: Callable


## `paint` gets the Control to draw on.
func _init(pixels: Vector2i, paint: Callable, detail := 1.0) -> void:
	name = "Sheet"
	size = Vector2i(Vector2(pixels) * detail)
	size_2d_override = pixels
	size_2d_override_stretch = true
	disable_3d = true
	msaa_2d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_paint = paint
	_page.size = pixels
	_page.draw.connect(func() -> void: _paint.call(_page))
	add_child(_page)


func redraw() -> void:
	_page.queue_redraw()
	render_target_update_mode = SubViewport.UPDATE_ONCE


## Paper with this on it. A little glow keeps small print readable.
func material(rough := 0.8, glow := 0.1) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_texture = get_texture()
	made.roughness = rough
	made.emission_enabled = true
	made.emission_texture = get_texture()
	made.emission_energy_multiplier = glow
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return made


static func text(on: Control, words: String, at: Vector2, font: String, points: int, ink: Color,
		align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var start := at - Vector2(width / 2.0, 0) if align == HORIZONTAL_ALIGNMENT_CENTER and width > 0.0 else at
	on.draw_string(Lettering.font(font), start, words, align, width, points, ink)
