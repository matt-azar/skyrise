extends Prop
## An old print in the frame that floor data draws. The origin is its middle, and it faces +Z.

const FOLDER := "res://art/pictures/cathedral_bells/"

@export var picture := "chime"
@export var width := 0.62
@export var height := 0.75
@export var says := ""


func _ready() -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(FOLDER + picture + ".jpg") as Texture2D
	paint.albedo_color = Color(0.95, 0.92, 0.85)
	paint.roughness = 0.7
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var sheet := QuadMesh.new()
	sheet.size = Vector2(width, height)
	sheet.material = paint
	part(sheet, Vector3(0, 0, 0.018))
	handle("Look at the picture", Vector3(width, height, 0.08), Vector3(0, 0, 0.03), func(_player: Player) -> void: Captions.say(self, says, 5.0))
