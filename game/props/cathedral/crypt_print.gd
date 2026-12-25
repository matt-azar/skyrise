extends Prop
## An old print in its frame.

const FOLDER := "res://art/textures/cathedral_crypt_prints/"

@export var picture := "coast"
@export var width := 1.0
@export var height := 0.8
@export var says := ""


func _ready() -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(FOLDER + picture + ".jpg") as Texture2D
	paint.albedo_color = Color(0.93, 0.89, 0.80)
	paint.roughness = 0.85
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var sheet := QuadMesh.new()
	sheet.size = Vector2(width, height)
	sheet.material = paint
	part(sheet, Vector3(0, 0, 0.0215))
	handle("Look at the picture", Vector3(width, height, 0.08), Vector3(0, 0, 0.03), func(_player: Player) -> void: Captions.say(self, says))
