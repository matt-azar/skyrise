extends MoonSuitsProp
## A framed photograph with a caption.

@export_file("*.jpg") var texture := ""
@export var width := 0.6
@export var caption := ""

var _frame: Node3D


func _ready() -> void:
	if texture.is_empty():
		return
	var picture := load(texture) as Texture2D
	var size := Vector2(width, width * picture.get_height() / picture.get_width())
	_frame = pivot(Vector3.ZERO)
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		box(Vector3(size.x + 0.07, 0.02, 0.025), Vector3(0, side * (size.y / 2.0 + 0.025), 0.0125), ALUMINUM, _frame)
		box(Vector3(0.02, size.y + 0.03, 0.025), Vector3(side * (size.x / 2.0 + 0.025), 0, 0.0125), ALUMINUM, _frame)
	box(Vector3(size.x + 0.05, size.y + 0.05, 0.008), Vector3(0, 0, 0.004), "#efece0 r0.9", _frame)
	var look := StandardMaterial3D.new()
	look.albedo_texture = picture
	look.roughness = 0.35
	var sheet := QuadMesh.new()
	sheet.size = size
	sheet.material = look
	part(sheet, Vector3(0, 0, 0.0095), _frame)
	var low := size.y / 2.0
	tape(caption, 0.02, Vector3(0, -low - 0.075, 0.003))
