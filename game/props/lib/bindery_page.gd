class_name LibBinderyPage
extends Control
## The title page of a book, or a card, set in type and drawn as ink on nothing.
## `picture` makes a viewport that holds one; `on` makes a material of it.

const PAGE := Vector2i(512, 768)
const CARD := Vector2i(576, 384)
const INK := Color("1c1816")
const SHADER := "res://game/props/lib/bindery_print.gdshader"
const ORNAMENTS := "res://art/grand_library/bindery/ornaments/%s.webp"

var what: Dictionary = {}

var _ornament: Texture2D # Drawn a frame later, so something must hold on to it.


## `about` has title, author, face and ornament, or for a card line_1, line_2, face, ornament and plate.
static func picture(about: Dictionary) -> SubViewport:
	var view := SubViewport.new()
	view.size = CARD if about.has("line_1") else PAGE
	view.disable_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var page := new()
	page.size = Vector2(view.size)
	page.what = about
	view.add_child(page)
	return view


static func change(view: SubViewport, about: Dictionary) -> void:
	var page := view.get_child(0) as Control
	page.set(&"what", about)
	page.queue_redraw()
	view.render_target_update_mode = SubViewport.UPDATE_ONCE


## Ink on paper, or with `metal` the type itself, backward.
static func on(view: SubViewport, metal := false) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = load(SHADER) as Shader
	paint.set_shader_parameter(&"words", view.get_texture())
	paint.set_shader_parameter(&"metal", metal)
	paint.set_shader_parameter(&"ink", 0.0 if metal else 1.0)
	return paint


static func ornament(index: int) -> String:
	var list: Array = LibBinderyJob.data().ornaments
	return String(list[posmod(index, list.size())].id)


static func face(index: int) -> String:
	var list: Array = LibBinderyJob.data().faces
	return String(list[posmod(index, list.size())].font)


func _draw() -> void:
	if what.has("line_1"):
		_draw_card()
	else:
		_draw_page()


func _draw_page() -> void:
	var font := Lettering.font(face(int(what.get("face", 0))))
	var wide := size.x - 90.0
	draw_rect(Rect2(20, 20, size.x - 40, size.y - 40), INK, false, 5.0)
	draw_rect(Rect2(30, 30, size.x - 60, size.y - 60), INK, false, 1.5)
	var y := _lines(font, String(what.get("title", "Untitled")), 64, 70.0, wide, 250.0)
	draw_rect(Rect2(size.x / 2.0 - 40, y + 12, 80, 2), INK)
	y = _lines(Lettering.font("serif_italic"), "by " + String(what.get("author", "A Reader")), 32, y + 22.0, wide, 90.0)
	var id := ornament(int(what.get("ornament", 0)))
	if id != "none":
		var room := size.y - 118.0 - y
		var side := clampf(room, 100.0, 300.0)
		_ornament = load(ORNAMENTS % id) as Texture2D
		draw_texture_rect(_ornament, Rect2((size.x - side) / 2.0, size.y - 112.0 - side, side, side), false, INK)
	_lines(Lettering.font("serif_bold"), "THE LANTHORN LIBRARY", 25, size.y - 100.0, wide, 34.0)
	_lines(Lettering.font("serif"), "Printed by hand", 20, size.y - 68.0, wide, 28.0)


func _draw_card() -> void:
	var font := Lettering.font(face(int(what.get("face", 0))))
	var plate := bool(what.get("plate", false))
	draw_rect(Rect2(14, 14, size.x - 28, size.y - 28), INK, false, 4.0)
	draw_rect(Rect2(22, 22, size.x - 44, size.y - 44), INK, false, 1.5)
	var id := ornament(int(what.get("ornament", 0)))
	var left := 40.0
	if id != "none":
		_ornament = load(ORNAMENTS % id) as Texture2D
		draw_texture_rect(_ornament, Rect2(38, 72, 236, 236), false, INK)
		left = 290.0
	var wide := size.x - left - 40.0
	var y := 78.0
	if plate:
		y = _lines(Lettering.font("serif_italic"), "From the books of", 25, y, wide, 60.0, left)
	y = _lines(font, String(what.get("line_1", "")), 44, y + 4.0, wide, 130.0, left)
	_lines(Lettering.font("serif"), String(what.get("line_2", "")), 27, y + 10.0, wide, 90.0, left)


## Sets words in the middle, smaller until they fit, and returns where they end.
func _lines(font: Font, words: String, points: int, top: float, wide: float, tall: float, left := 45.0) -> float:
	var room := font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, wide, points)
	while points > 12 and (room.y > tall or _widest(font, words, points) > wide):
		points -= 2
		room = font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, wide, points)
	draw_multiline_string(font, Vector2(left, top + font.get_ascent(points)), words, HORIZONTAL_ALIGNMENT_CENTER, wide, points, -1, INK)
	return top + room.y


func _widest(font: Font, words: String, points: int) -> float:
	var most := 0.0
	for word: String in words.split(" "):
		most = maxf(most, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x)
	return most
