class_name SkyLook
## How SkyOS looks: its colors, type and controls. Dark navy with warm amber.

const NIGHT := Color("0a1120")
const PANEL := Color("131d33")
const RAISED := Color("1d2a47")
const HOVER := Color("28395e")
const LINE := Color("33456b")
const INK := Color("ece6d8")
const DIM := Color("93a1bd")
const AMBER := Color("f3ac3f")
const DEEP_AMBER := Color("a8691a")
const RED := Color("e0634f")
const PAPER := Color("f3ebda")
const PAPER_INK := Color("262b38")

const TITLE := "sign"
const PLAIN := "sign_light"

static var _theme: Theme
# Text drawn by hand needs its font to outlive the call.
static var _fonts: Dictionary[String, Font] = {}


## The look of every control inside SkyOS.
static func theme() -> Theme:
	if _theme != null:
		return _theme
	var made := Theme.new()
	made.default_font = Lettering.font(TITLE)
	made.default_font_size = 23
	made.set_color("font_color", "Label", INK)
	for kind: String in ["Button", "LineEdit", "TextEdit"]:
		made.set_color("font_color", kind, INK)
	for state: String in ["font_hover_color", "font_focus_color", "font_hover_pressed_color"]:
		made.set_color(state, "Button", INK)
	made.set_color("font_pressed_color", "Button", NIGHT)
	made.set_color("font_hover_pressed_color", "Button", NIGHT)
	made.set_color("font_disabled_color", "Button", Color(DIM, 0.5))
	made.set_stylebox("normal", "Button", box(RAISED, 6, 14, 6, LINE))
	made.set_stylebox("hover", "Button", box(HOVER, 6, 14, 6, LINE))
	made.set_stylebox("pressed", "Button", box(AMBER, 6, 14, 6, AMBER))
	made.set_stylebox("hover_pressed", "Button", box(AMBER, 6, 14, 6, AMBER))
	made.set_stylebox("disabled", "Button", box(PANEL, 6, 14, 6, RAISED))
	made.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), 6, 14, 6, AMBER))
	for kind: String in ["LineEdit", "TextEdit"]:
		made.set_stylebox("normal", kind, box(NIGHT, 6, 14, 8, LINE))
		made.set_stylebox("focus", kind, box(Color(0, 0, 0, 0), 6, 14, 8, DEEP_AMBER))
		made.set_color("caret_color", kind, AMBER)
		made.set_color("selection_color", kind, Color(DEEP_AMBER, 0.6))
		made.set_color("font_placeholder_color", kind, Color(DIM, 0.7))
	made.set_color("default_color", "RichTextLabel", INK)
	made.set_color("selection_color", "RichTextLabel", Color(DEEP_AMBER, 0.6))
	for bar: String in ["VScrollBar", "HScrollBar"]:
		made.set_stylebox("scroll", bar, box(Color(NIGHT, 0.5), 5, 5, 5))
		made.set_stylebox("grabber", bar, box(LINE, 5, 5, 5))
		made.set_stylebox("grabber_highlight", bar, box(DEEP_AMBER, 5, 5, 5))
		made.set_stylebox("grabber_pressed", bar, box(AMBER, 5, 5, 5))
	_theme = made
	return made


## A flat panel. [param edge] draws a thin border when it is not clear.
static func box(color: Color, radius := 0, across := 0, down := 0, edge := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var made := StyleBoxFlat.new()
	made.bg_color = color
	made.set_corner_radius_all(radius)
	made.content_margin_left = across
	made.content_margin_right = across
	made.content_margin_top = down
	made.content_margin_bottom = down
	if edge.a > 0.0:
		made.border_color = edge
		made.set_border_width_all(1)
	return made


static func label(text: String, size := 23, color := INK, font := TITLE) -> Label:
	var made := Label.new()
	made.text = text
	Lettering.apply(made, font, size, color)
	return made


## Keyboard focus stays with the program unless [param takes_focus].
static func button(text: String, action: Callable, takes_focus := false) -> Button:
	var made := Button.new()
	made.text = text
	made.focus_mode = Control.FOCUS_ALL if takes_focus else Control.FOCUS_NONE
	made.pressed.connect(action)
	return made


static func panel(color: Color, radius := 0, across := 0, down := 0) -> PanelContainer:
	var made := PanelContainer.new()
	made.add_theme_stylebox_override("panel", box(color, radius, across, down))
	return made


static func font_of(id: String) -> Font:
	if not _fonts.has(id):
		_fonts[id] = Lettering.font(id)
	return _fonts[id]


## One line of text that ends in "..." where it runs out of room. `at` is its top left.
static func write(on: CanvasItem, text: String, at: Vector2, width: float, size: int, color: Color, font := TITLE) -> void:
	var line := TextLine.new()
	line.add_string(text, font_of(font), size)
	line.width = width
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.draw(on.get_canvas_item(), at, color)


static func text_width(text: String, size: int, font := TITLE) -> float:
	return font_of(font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## Draws a small picture described in data, on a grid 32 wide. Shapes are
## ["rect", x, y, w, h, color, radius], ["circle", x, y, r, color],
## ["line", x, y, x, y, width, color] and ["poly", [x, y, ...], color].
static func draw_icon(on: CanvasItem, shapes: Array, at: Vector2, size: float) -> void:
	var unit := size / 32.0
	for shape: Array in shapes:
		match shape[0]:
			"rect":
				var style := box(Color(shape[5]), roundi(float(shape[6]) * unit) if shape.size() > 6 else 0)
				on.draw_style_box(style, Rect2(at + Vector2(shape[1], shape[2]) * unit, Vector2(shape[3], shape[4]) * unit))
			"circle":
				on.draw_circle(at + Vector2(shape[1], shape[2]) * unit, shape[3] * unit, Color(shape[4]), true, -1.0, true)
			"line":
				on.draw_line(at + Vector2(shape[1], shape[2]) * unit, at + Vector2(shape[3], shape[4]) * unit,
						Color(shape[6]), shape[5] * unit, true)
			"poly":
				var points := PackedVector2Array()
				for i: int in range(0, (shape[1] as Array).size(), 2):
					points.append(at + Vector2(shape[1][i], shape[1][i + 1]) * unit)
				on.draw_colored_polygon(points, Color(shape[2]))
