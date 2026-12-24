class_name HauntedParlorArt
## Pictures and words that the parlor and the music room share.

const TEXTURES := "res://art/textures/haunted_parlor/"

static var _words: Dictionary = {}


## data/haunted_parlor.json.
static func words() -> Dictionary:
	if _words.is_empty():
		_words = Building.read_json("res://data/haunted_parlor.json")
	return _words


## A flat picture cut from a texture. `part` is in fractions of it.
static func picture(size: Vector2, file: String, part := Rect2(0, 0, 1, 1), torn := false) -> QuadMesh:
	var sheet := QuadMesh.new()
	sheet.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(TEXTURES + file) as Texture2D
	paint.uv1_scale = Vector3(part.size.x, part.size.y, 1)
	paint.uv1_offset = Vector3(part.position.x, part.position.y, 0)
	paint.roughness = 0.75
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED if torn else BaseMaterial3D.CULL_BACK
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if torn:
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	sheet.material = paint
	return sheet
