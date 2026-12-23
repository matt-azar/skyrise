class_name Lettering
## The typefaces in art/fonts, by the short names props and pages use.

const FOLDER := "res://art/fonts/"


static func font(id: String) -> Font:
	var path := FOLDER + id + ".ttf"
	return load(path) as Font if ResourceLoader.exists(path) else ThemeDB.fallback_font


static func apply(label: Control, id: String, size: int, color: Color) -> void:
	label.add_theme_font_override("font", font(id))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
