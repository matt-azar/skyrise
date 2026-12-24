class_name Lettering
## The typefaces in art/fonts, by the short names props and pages use.

const FOLDER := "res://art/fonts/"

static var _fonts: Dictionary[String, Font] = {} # Kept, or text drawn by hand turns into blocks.


static func font(id: String) -> Font:
	if not _fonts.has(id):
		var path := FOLDER + id + ".ttf"
		_fonts[id] = load(path) as Font if ResourceLoader.exists(path) else ThemeDB.fallback_font
	return _fonts[id]


## Has Godot make every kind of shader that `Label3D` uses, and keep them. It makes each
## when the first such label comes, which holds up that frame for 0.1 s or more.
static func prepare(parent: Node) -> void:
	for filter: BaseMaterial3D.TextureFilter in [BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS,
			BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC]:
		for shaded: bool in [false, true]:
			var label := Label3D.new()
			label.text = "."
			label.texture_filter = filter
			label.shaded = shaded
			label.position = Vector3.DOWN * 900.0
			parent.add_child(label)
			label.get_tree().create_timer(0.5).timeout.connect(label.queue_free)


static func apply(label: Control, id: String, size: int, color: Color) -> void:
	label.add_theme_font_override("font", font(id))
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
