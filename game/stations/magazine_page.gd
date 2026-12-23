class_name MagazinePage
extends ColorRect
## One page of a magazine, laid out from its data. Page -1 is the cover.

const SIZE := Vector2i(900, 1180)
const MARGIN := 72
const BAND := 270 # Holds the cover lines.

var column: VBoxContainer

var _ink: Color
var _accent: Color


func _init(data: Dictionary, page: int) -> void:
	size = SIZE
	color = Color(data.paper)
	_ink = Color(data.ink)
	_accent = Color(data.accent)
	column = VBoxContainer.new()
	column.position = Vector2(MARGIN, MARGIN)
	column.size = Vector2(SIZE.x - 2 * MARGIN, 0)
	column.add_theme_constant_override("separation", 20)
	if page < 0:
		_lay_out_cover(data)
		return
	add_child(column)
	for block: Dictionary in data.pages[page].blocks:
		_add_block(block)
	var foot := _label("%s     %d" % [data.title, page + 1] if page % 2 == 1 else "%d     %s" % [page + 1, data.title], 19, _ink)
	foot.position = Vector2(MARGIN, SIZE.y - 56)
	foot.size.x = SIZE.x - 2 * MARGIN
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if page % 2 == 1 else HORIZONTAL_ALIGNMENT_LEFT
	add_child(foot)


## The room there is for blocks above the page number.
static func room() -> float:
	return SIZE.y - MARGIN - 70.0


func _lay_out_cover(data: Dictionary) -> void:
	var paper := color
	var picture := MagazineArt.new(data.cover.art, color, _ink, _accent)
	color = picture.backdrop()
	picture.position.y = 250
	picture.size = Vector2(SIZE.x, SIZE.y - 250 - BAND)
	add_child(picture)
	var band := ColorRect.new()
	band.color = _ink
	band.position.y = SIZE.y - BAND
	band.size = Vector2(SIZE.x, BAND)
	add_child(band)
	add_child(column)
	column.add_theme_constant_override("separation", 4)
	var title := _label(data.title, 200, paper, true)
	# Fill the width, whatever the length of the name.
	var font := title.get_theme_font("font")
	var wide := font.get_string_size(data.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 200).x
	title.add_theme_font_size_override("font_size", mini(190, floori(200 * column.size.x / wide)))
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	column.add_child(title)
	column.add_child(_label(data.tagline + "     " + data.issue, 25, paper))
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 10)
	for line: String in data.cover.lines:
		lines.add_child(_label(line, 40, paper, true))
	lines.position = Vector2(MARGIN, SIZE.y - BAND + 36)
	lines.size.x = column.size.x
	add_child(lines)


func _add_block(block: Dictionary) -> void:
	if block.has("kicker"):
		column.add_child(_label(String(block.kicker).to_upper(), 23, _accent, true))
	elif block.has("title"):
		column.add_child(_label(block.title, 62, _ink, true))
	elif block.has("by"):
		column.add_child(_label(block.by, 24, _accent))
	elif block.has("quote"):
		column.add_child(_label("\u201c%s\u201d" % block.quote, 36, _accent, true))
	elif block.has("text"):
		column.add_child(_label(block.text, 29, _ink))
	elif block.has("list"):
		for line: String in block.list:
			column.add_child(_label(line, 29, _ink))
	elif block.has("art"):
		var picture := MagazineArt.new(block.art, color, _ink, _accent)
		picture.custom_minimum_size.y = block.get("height", 300)
		column.add_child(picture)


func _label(text: String, font_size: int, tint: Color, bold := false) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	label.add_theme_constant_override("line_spacing", roundi(font_size * 0.12))
	if bold:
		var font := FontVariation.new()
		font.base_font = ThemeDB.fallback_font
		font.variation_embolden = 0.9
		font.spacing_glyph = -1
		label.add_theme_font_override("font", font)
	return label
