class_name LibBinderyPaper
## Marbled papers: Wren's own, in art/grand_library/bindery/, and those the player
## made, which are small pictures kept as text. Both are named by one String.

const FOLDER := "res://art/grand_library/bindery/"
const MADE := "webp:" ## What the name of a paper the player made starts with.

static var _kept: Dictionary[String, StandardMaterial3D] = {}


## The paper as a material, for anything it covers.
static func of(paper: String) -> StandardMaterial3D:
	if _kept.has(paper):
		return _kept[paper]
	var paint := StandardMaterial3D.new()
	paint.roughness = 0.5
	paint.albedo_texture = picture(paper)
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_kept[paper] = paint
	return paint


static func picture(paper: String) -> Texture2D:
	if paper.begins_with(MADE):
		var image := Image.new()
		if image.load_webp_from_buffer(Marshalls.base64_to_raw(paper.trim_prefix(MADE))) != OK:
			return null
		image.generate_mipmaps()
		return ImageTexture.create_from_image(image)
	var path := FOLDER + paper + ".webp"
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


## The name for a picture the player made.
static func name_of(image: Image) -> String:
	return MADE + Marshalls.raw_to_base64(image.save_webp_to_buffer(true, 0.72))
