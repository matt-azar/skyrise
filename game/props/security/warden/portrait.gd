extends Prop
## A framed picture, hung by its middle: an earlier warden, or one of the
## warden's own pictures. The safe's numbers are on three of the plates.

const SHEET := "res://art/textures/security/warden_portraits.webp"
const SITTERS: Array[Array] = [
	["O. HALE", "1911 - 1924", "Looking to your left."],
	["M. QUARRY", "1924 - 1937", "Looking to your right."],
	["D. ASHLORNE", "1937 - 1941", "Looking to your right."],
	["C. TEMPERLEY", "1941 - 1958", "Looking to your left."],
	["R. WINTERSET", "1958 - 1969", "Looking to your left."],
	["E. PRUITT", "1969 -", "The painter tried the front first."],
	["ALL WELL", "", "Every window is lit. Nobody has gone up to look."],
	["", "", "Cross stitch, by several hands. The eye was not in the pattern."],
]

@export var sitter := 0


func _ready() -> void:
	var size := Vector2(0.46, 0.575)
	var paint := StandardMaterial3D.new()
	paint.roughness = 0.5
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	match sitter:
		6:
			size = Vector2(1.6, 1.0)
			paint.albedo_texture = load("res://art/textures/security/warden_view.webp") as Texture2D
		7:
			size = Vector2(0.66, 0.66)
			paint.albedo_texture = load("res://art/textures/security/warden_sampler.webp") as Texture2D
		_:
			paint.albedo_texture = load(SHEET) as Texture2D
			paint.uv1_scale = Vector3(1.0 / 3.0, 0.5, 1)
			paint.uv1_offset = Vector3(sitter % 3 / 3.0, sitter / 3 / 2.0, 0)
	rounded(Vector3(size.x + 0.1, size.y + 0.1, 0.03), 0.01, Vector3(0, 0, 0.015), "#2e1d13 r0.5" if sitter != 7 else "pent_walnut")
	rounded(Vector3(size.x + 0.035, size.y + 0.035, 0.036), 0.006, Vector3(0, 0, 0.018), "hotel_brass")
	var canvas := QuadMesh.new()
	canvas.size = size
	canvas.material = paint
	part(canvas, Vector3(0, 0, 0.0375))
	var who: Array = SITTERS[sitter]
	if not String(who[0]).is_empty():
		var low := -size.y / 2.0 - 0.1
		box(Vector3(0.24, 0.062, 0.008), Vector3(0, low, 0.004), "hotel_brass")
		var has_years := not String(who[1]).is_empty()
		words(who[0], 0.021, Vector3(0, low + (0.011 if has_years else 0.0), 0.009), Color("1c1408"), "serif_bold")
		if has_years:
			words(who[1], 0.021, Vector3(0, low - 0.014, 0.009), Color("1c1408"), "serif_bold")
	handle("Look at the picture", Vector3(size.x, size.y, 0.06), Vector3(0, 0, 0.03), func(_player: Player) -> void:
		var name_line := "" if String(who[1]).is_empty() else String(who[0]).capitalize() + ", " + String(who[1]) + ". "
		Captions.say(self, name_line + String(who[2])))
