class_name JukeboxCards
extends Control
## The title strips of a jukebox, drawn onto a texture. The jukebox shows all of
## them and a wall box shows a page at a time.

enum Lamp { OFF, SELECTED, QUEUED, PLAYING }

const FILE := "res://data/bowling_records.json"
const PAPER := Color("f3e6c4")
const INK := Color("2a2230")
const PEN := Color("2c3f8c")
const LAMPS: Dictionary[Lamp, Color] = {
	Lamp.OFF: Color("4a3a30"), Lamp.SELECTED: Color("ff8a3c"), Lamp.QUEUED: Color("ffd36a"), Lamp.PLAYING: Color("5ff0e4"),
}

static var _records: Array = []

var columns := 2
var rows := 7
## The record in the first place.
var first := 0
var lit := true
## The last place shows this instead of a card, if there is room for it.
var notice := ""
## Which lamps are on, by record.
var lamps: Dictionary[int, Lamp] = {}
## The record being pointed at, or -1.
var marked := -1


static func records() -> Array:
	if _records.is_empty():
		_records = Building.read_json(FILE).records
	return _records


## A material that shows these cards, lit from behind. They are only drawn again
## after `refresh`.
func on_a_screen(owner_node: Node, pixels: Vector2i) -> StandardMaterial3D:
	var screen := SubViewport.new()
	screen.size = pixels
	screen.disable_3d = true
	screen.render_target_update_mode = SubViewport.UPDATE_ONCE
	owner_node.add_child(screen)
	size = pixels
	screen.add_child(self)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.BLACK
	material.roughness = 0.35
	material.emission_enabled = true
	material.emission_texture = screen.get_texture()
	material.emission_energy_multiplier = 0.85
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material


func refresh() -> void:
	for old: Node in get_children():
		old.queue_free()
	for place: int in columns * rows:
		var record := first + place
		if record < records().size():
			_write_card(_cell(place), record)
		elif _is_notice(place):
			_write(notice, "sign", _cell(place).size.y * 0.35, _cell(place).grow(-_cell(place).size.y * 0.2), Color("ffb469") if lit else Color("3a2a1c"), true)
	queue_redraw()
	(get_viewport() as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


func _cell(place: int) -> Rect2:
	var cell := size / Vector2(columns, rows)
	return Rect2(Vector2(floori(float(place) / rows), place % rows) * cell, cell)


func _is_notice(place: int) -> bool:
	return not notice.is_empty() and place == columns * rows - 1


func _button(cell: Rect2) -> Rect2:
	var gap := cell.size.y * 0.07
	return Rect2(cell.position + Vector2(gap * 2.0, gap), Vector2.ONE * (cell.size.y - gap * 2.0))


func _card(cell: Rect2) -> Rect2:
	var gap := cell.size.y * 0.07
	var left := _button(cell).end.x + gap * 2.0
	return Rect2(left, cell.position.y + gap, cell.end.x - left - gap * 2.0, cell.size.y - gap * 2.0)


func _light(record: int) -> Color:
	var amount := (1.0 if lamps.get(record, Lamp.OFF) != Lamp.OFF else 0.8) if lit else 0.12
	return Color(amount, amount, amount)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("150f10"))
	for place: int in columns * rows:
		if first + place < records().size():
			_draw_card(_cell(place), first + place)
		elif _is_notice(place):
			draw_style_box(_rounded(Color("241208"), 8.0), _cell(place).grow(-_cell(place).size.y * 0.09))


func _draw_card(cell: Rect2, record: int) -> void:
	var data: Dictionary = records()[record]
	var lamp: Lamp = lamps.get(record, Lamp.OFF)
	var button := _button(cell)
	var side := button.size.y
	draw_style_box(_rounded(Color("8f9396") * _light(record), side * 0.2), button)
	draw_style_box(_rounded(LAMPS[lamp] if lit else LAMPS[Lamp.OFF].darkened(0.6), side * 0.14), button.grow(-side * 0.13))
	var card := _card(cell)
	draw_rect(card, PAPER * _light(record))
	if not data.get("written", false):
		var band := Color(String(data.label)) * _light(record)
		draw_rect(Rect2(card.position.x, card.position.y + side * 0.54, card.size.x, side * 0.035), band)
		draw_rect(Rect2(card.position, Vector2(side * 0.16, side)), band)
		draw_rect(Rect2(card.end.x - side * 0.16, card.position.y, side * 0.16, side), band)
	if record == marked:
		draw_rect(card.grow(-1.5), Color("ff7a3c"), false, side * 0.06)


func _write_card(cell: Rect2, record: int) -> void:
	var data: Dictionary = records()[record]
	var button := _button(cell)
	var side := button.size.y
	var off: bool = lamps.get(record, Lamp.OFF) == Lamp.OFF
	_write(str(record + 1), "bold", side * 0.5, button.grow(-side * 0.1), Color("c8b89a") * _light(record) if off else INK, true)
	var card := _card(cell)
	if data.get("written", false):
		_write(data.title, "hand", side * 0.72, card.grow_individual(-side * 0.5, 0, 0, 0), PEN * _light(record), false)
		return
	var inside := card.grow_individual(-side * 0.28, 0, -side * 0.28, 0)
	_write(data.title, "bold", side * 0.46, Rect2(inside.position, Vector2(inside.size.x, side * 0.56)), INK * _light(record), true)
	_write(data.artist, "typed", side * 0.3, Rect2(inside.position + Vector2(0, side * 0.56), Vector2(inside.size.x, side * 0.42)), INK * _light(record), true)


## One line in a box, made smaller if it is too long.
func _write(text: String, font: String, high: float, box: Rect2, color: Color, centred: bool) -> void:
	var wide := Lettering.font(font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(high)).x
	var label := Label.new()
	Lettering.apply(label, font, int(high * minf(1.0, box.size.x / maxf(wide, 1.0))), Color(color, 1.0))
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centred else HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.position = box.position
	label.size = box.size
	add_child(label)


func _rounded(color: Color, radius: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color, 1.0)
	style.set_corner_radius_all(int(radius))
	return style
