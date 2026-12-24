class_name Lettering
## The typefaces in art/fonts, by the short names props and pages use.

const FOLDER := "res://art/fonts/"

static var _fonts: Dictionary[String, Font] = {} # Kept, or text drawn by hand turns into blocks.


static func font(id: String) -> Font:
	if not _fonts.has(id):
		var path := FOLDER + id + ".ttf"
		_fonts[id] = load(path) as Font if ResourceLoader.exists(path) else ThemeDB.fallback_font
	return _fonts[id]


static func apply(label: Control, id: String, size: int, color: Color) -> void:
	label.add_theme_font_override("font", font(id))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
