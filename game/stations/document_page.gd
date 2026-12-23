class_name DocumentPage
extends ColorRect
## One page of a note, letter, form or sign, laid out from its data.
##
## Blocks: title, text, small, hand (handwriting), stamp, line, gap, columns.

const WIDTH := 800
const MARGIN := 64

## Paper, ink, accent, heading font, body font, body size.
const STYLES: Dictionary[String, Array] = {
	"letter": ["efe8d6", "2a2622", "7a2a22", "serif_bold", "serif", 34],
	"typed": ["ece6d4", "26241f", "7a2a22", "typed", "typed", 30],
	"note": ["f1e9a8", "26304a", "a03028", "hand", "hand", 52],
	"plain": ["f2f0ea", "202328", "1f5a7a", "sign", "sign_light", 36],
	"menu": ["20262a", "f0e8d0", "e0b050", "bold", "sign_light", 36],
	"deco": ["1d2a2c", "e9d9a8", "d0a850", "deco", "serif", 34],
	"plaque": ["2b2a27", "e6dcc0", "c8a860", "serif_bold", "serif", 36],
	"terminal": ["06140c", "62f08a", "b8ffca", "terminal", "terminal", 38],
	"newspaper": ["ddd5c0", "1f1d1a", "1f1d1a", "serif_bold", "serif", 26],
	"blueprint": ["1c3f66", "dce8f2", "ffffff", "sign", "sign_light", 32],
}

var column: VBoxContainer
var _ink: Color
var _accent: Color
var _style: Array


func _init(data: Dictionary, page: int) -> void:
	_style = STYLES[String(data.get("style", "plain"))]
	color = Color(String(data.get("paper", _style[0])))
	_ink = Color(String(data.get("ink", _style[1])))
	_accent = Color(String(data.get("accent", _style[2])))
	size = pixels(data)
	column = VBoxContainer.new()
	column.position = Vector2(MARGIN, MARGIN)
	column.size = Vector2(WIDTH - 2 * MARGIN, 0)
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	for block: Dictionary in data.pages[page]:
		_add_block(block)


static func pixels(data: Dictionary) -> Vector2i:
	var shape: Array = data.get("size", [0.21, 0.28])
	return Vector2i(WIDTH, roundi(WIDTH * float(shape[1]) / float(shape[0])))


func _add_block(block: Dictionary) -> void:
	var body: int = block.get("points", _style[5])
	var center: bool = block.get("center", false)
	if block.has("title"):
		_label(block.title, _style[3], block.get("points", roundi(body * 1.7)), _accent, center)
	elif block.has("text"):
		_label(block.text, _style[4], body, _ink, center)
	elif block.has("small"):
		_label(block.small, _style[4], roundi(body * 0.72), _ink.lerp(color, 0.25), center)
	elif block.has("hand"):
		_label(block.hand, "hand", block.get("points", 50), Color(String(block.get("color", "25356b"))), center)
	elif block.has("stamp"):
		var label := _label(block.stamp, "bold", block.get("points", 64), Color(String(block.get("color", "b0302a"))), true)
		label.modulate.a = 0.75
	elif block.has("gap"):
		var space := Control.new()
		space.custom_minimum_size.y = block.gap
		column.add_child(space)
	elif block.has("line"):
		var rule := ColorRect.new()
		rule.color = _accent
		rule.custom_minimum_size.y = 3
		column.add_child(rule)
	elif block.has("columns"): # Rows of cells, lined up.
		var rows: Array = block.columns
		var grid := GridContainer.new()
		grid.columns = (rows[0] as Array).size()
		grid.add_theme_constant_override("h_separation", 28)
		column.add_child(grid)
		for row: Array in rows:
			for cell: String in row:
				var label := Label.new()
				label.text = cell
				Lettering.apply(label, _style[4], body, _ink)
				grid.add_child(label)


func _label(text: String, font: String, points: int, tint: Color, center: bool) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	Lettering.apply(label, font, points, tint)
	column.add_child(label)
	return label
