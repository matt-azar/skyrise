class_name DinerJukeCards
extends Control
## Title strips, drawn onto a texture: both sides of a record on a slip of card, with the label's color
## across the middle. The jukebox shows all ten, and the wall boxes share one sheet with every page on it.

enum Lamp { OFF, CHOSEN, QUEUED, PLAYING }

const PAPER := Color("f6ecd2")
const INK := Color("23201f")
const RED := Color("b3202a")
const LAMPS: Dictionary[Lamp, Color] = {Lamp.OFF: Color("55413a"), Lamp.CHOSEN: Color("ff6f52"), Lamp.QUEUED: Color("ffcf5c"), Lamp.PLAYING: Color("66f2e2")}
const PAGE := 2 # Records on a page of a wall box.

var columns := 2
var rows := 5
## Space around the strips of a page, for the holes it hangs by.
var margin := 0.0
var lamps: Dictionary[int, Lamp] = {}
var chosen := -1
var _screen: SubViewport


## Draws this onto a texture, and again after each `refresh`.
func texture(on: Node, pixels: Vector2i) -> ViewportTexture:
	_screen = SubViewport.new()
	_screen.size = pixels
	_screen.disable_3d = true
	_screen.render_target_update_mode = SubViewport.UPDATE_ONCE
	size = pixels
	_screen.add_child(self)
	on.add_child(_screen)
	return _screen.get_texture()


## Paper lit from behind.
static func lit(picture: Texture2D, power := 0.8) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.BLACK
	material.roughness = 0.3
	material.emission_enabled = true
	material.emission_texture = picture
	material.emission_energy_multiplier = power
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material


func refresh() -> void:
	queue_redraw()
	if _screen != null:
		_screen.render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("1a1213") if margin == 0.0 else Color("d8cdb2"))
	var cell := size / Vector2(columns, rows)
	for slot: int in DinerJukeRecords.all().size() / 2:
		var place := Rect2(Vector2(slot / rows, slot % rows) * cell, cell)
		if margin > 0.0:
			place = place.grow_individual(-cell.x * margin, 0, -cell.x * margin, 0)
		_strip(place.grow(-cell.y * 0.045), slot)
	if margin > 0.0:
		_last_page(Rect2(Vector2(columns - 1, 0) * cell, Vector2(cell.x, size.y)))


func _strip(place: Rect2, slot: int) -> void:
	var tall := place.size.y
	var lampwide := tall * 0.4
	for flip: int in 2:
		var index := slot * 2 + flip
		var side := DinerJukeRecords.side(index)
		var lamp: Lamp = lamps.get(index, Lamp.OFF)
		if lamp == Lamp.OFF and index == chosen:
			lamp = Lamp.CHOSEN
		var line := Rect2(place.position.x, place.position.y + tall * 0.5 * flip, place.size.x, tall * 0.5)
		var button := Rect2(line.position + Vector2(tall * 0.02, tall * 0.035), Vector2(lampwide, line.size.y - tall * 0.07))
		draw_style_box(_rounded(LAMPS[lamp], tall * 0.1), button)
		_write(DinerJukeRecords.code(index), "bold", tall * 0.3, button, Color("d9c6a4") if lamp == Lamp.OFF else INK, true)
	var card := Rect2(place.position.x + lampwide + tall * 0.1, place.position.y, place.size.x - lampwide - tall * 0.1, tall)
	var about := DinerJukeRecords.side(slot * 2)
	draw_rect(card, PAPER)
	var band := Rect2(card.position.x, card.position.y + tall * 0.37, card.size.x, tall * 0.26)
	draw_rect(band, Color(String(about.color)))
	for edge: float in [0.0, 1.0]: # An arrow at either end, as on every strip ever typed
		var x := card.position.x + card.size.x * edge
		var into := tall * 0.12 * (1.0 - edge * 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x, card.position.y + tall * 0.18), Vector2(x + into, band.position.y), Vector2(x + into, band.end.y), Vector2(x, card.position.y + tall * 0.82)]), Color(String(about.color)))
	for flip: int in 2:
		var index := slot * 2 + flip
		var line := Rect2(card.position.x + tall * 0.16, card.position.y + tall * 0.635 * flip, card.size.x - tall * 0.32, tall * 0.365)
		if index == chosen:
			draw_rect(line.grow_individual(tall * 0.03, -tall * 0.02, tall * 0.03, -tall * 0.02), Color("ffd98a"))
		_write(DinerJukeRecords.title(index), "typed", tall * 0.31, line, RED if index == chosen else INK, true)
	var artist := String(about.artist)
	if artist != String(DinerJukeRecords.side(slot * 2 + 1).artist):
		artist = "%s  *  %s" % [artist.get_slice(",", 0), DinerJukeRecords.side(slot * 2 + 1).artist]
	_write(artist, "typed", tall * 0.2, band.grow_individual(-tall * 0.16, 0, -tall * 0.16, 0), Color(String(about.ink)), true)


## The card behind the last records in a wall box.
func _last_page(place: Rect2) -> void:
	var tall := place.size.y
	draw_rect(place.grow(-tall * 0.05), Color("2a9d96"))
	_write("Friday", "script", tall * 0.2, Rect2(place.position + Vector2(0, tall * 0.1), Vector2(place.size.x, tall * 0.22)), Color("fff3d6"), true)
	_write("Hop", "script", tall * 0.27, Rect2(place.position + Vector2(0, tall * 0.33), Vector2(place.size.x, tall * 0.27)), Color("fff3d6"), true)
	_write("in the juke room", "sign", tall * 0.075, Rect2(place.position + Vector2(0, tall * 0.65), Vector2(place.size.x, tall * 0.09)), Color("fff3d6"), true)
	_write("Free play tonight", "sign", tall * 0.075, Rect2(place.position + Vector2(0, tall * 0.77), Vector2(place.size.x, tall * 0.09)), Color("ffe08a"), true)


## One line in a box, made smaller if it is too long.
func _write(text: String, font: String, high: float, box: Rect2, color: Color, centered: bool) -> void:
	var face := Lettering.font(font)
	var wide := face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(high)).x
	var fit := int(high * minf(1.0, box.size.x / maxf(wide, 1.0)))
	var base := box.position.y + (box.size.y + face.get_ascent(fit) - face.get_descent(fit)) / 2.0
	draw_string(face, Vector2(box.position.x, base), text, HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT, box.size.x, fit, color)


func _rounded(color: Color, radius: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(int(radius))
	return style
