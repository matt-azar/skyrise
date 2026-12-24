extends Prop
## A framed sign or poster on a wall. The origin is the middle of its lower edge.

@export var picture := ""
@export var width := 0.6
@export var height := 0.8


func _ready() -> void:
	rounded(Vector3(width + 0.05, height + 0.05, 0.02), 0.006, Vector3(0, height / 2.0, 0.008), "security_iron")
	var sheet := QuadMesh.new()
	sheet.size = Vector2(width, height)
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = load("res://art/textures/%s.png" % picture) as Texture2D
	paper.roughness = 0.45
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sheet.material = paper
	part(sheet, Vector3(0, height / 2.0, 0.0195))
