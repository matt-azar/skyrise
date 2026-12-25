class_name CasinoPoster
extends Prop
## A real vintage poster in a thin brass frame, from art/textures/casino_posters. Its origin is
## at the middle of the bottom edge, on the wall, and it faces +Z.

@export var poster := "high_rollers_1"
@export var height := 1.2


func _ready() -> void:
	var picture := load("res://art/textures/casino_posters/%s.jpg" % poster) as Texture2D
	var size := Vector2(height * picture.get_width() / picture.get_height(), height)
	rounded(Vector3(size.x + 0.06, size.y + 0.06, 0.03), 0.008, Vector3(0, size.y / 2.0, 0.015), "#a8874a r0.4 m0.6")
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = picture
	paint.roughness = 0.6
	var sheet := QuadMesh.new()
	sheet.size = size
	sheet.material = paint
	part(sheet, Vector3(0, size.y / 2.0, 0.0315))
