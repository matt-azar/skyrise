extends Prop
## A whale chart in districts of five degrees, spread on the library's table.

const CHART := "res://art/textures/moby_library/chart.jpg"
const HIGH := 0.752

var _told := 0


func _ready() -> void:
	var sheet := QuadMesh.new()
	sheet.size = Vector2(1.34, 0.9)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(CHART) as Texture2D
	paint.roughness = 0.9
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sheet.material = paint
	part(sheet, Vector3(0, HIGH + 0.003, 0)).rotation.x = -PI / 2.0
	var look := station("Look over the chart", "", Vector3(1.4, 0.06, 0.95), Vector3(0, HIGH, 0), Vector3(0, HIGH + 0.98, 0.16), Vector3(0, HIGH, 0.01))
	look.event_name = &"item_read"
	look.began.connect(func() -> void:
		var said: Array = MobyLibraryShapes.words().chart
		sound("page", Vector3(0, HIGH, 0), -12.0, 0.8)
		look.say_hint("“… %s”" % said[_told % said.size()])
		_told += 1)
