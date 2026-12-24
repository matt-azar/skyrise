extends MoonSuitsProp
## A framed photograph. Some hang on their side, because the man in them is walking on a wall.

@export_file("*.jpg") var texture := ""
@export var width := 0.6
## Degrees it has been hung at.
@export var hung := 0.0
@export var caption := ""

var _frame: Node3D
var _is_busy := false


func _ready() -> void:
	if texture.is_empty():
		return
	var picture := load(texture) as Texture2D
	var size := Vector2(width, width * picture.get_height() / picture.get_width())
	_frame = pivot(Vector3.ZERO)
	_frame.rotation.z = deg_to_rad(hung)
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
	var low := size.x / 2.0 if absf(hung) == 90.0 else size.y / 2.0
	tape(caption, 0.02, Vector3(0, -low - 0.075, 0.003))
	if hung != 0.0:
		handle("Straighten the picture", Vector3(size.y, size.x, 0.08), Vector3(0, 0, 0.03), func(_player: Player) -> void: _straighten())


func _straighten() -> void:
	if _is_busy:
		return
	_is_busy = true
	sound("moon_suits_wood", Vector3.ZERO, -10.0, 1.1)
	var tween := create_tween()
	tween.tween_property(_frame, "rotation:z", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(1.6)
	tween.tween_callback(func() -> void: Captions.say(self, "No. It was right before."))
	tween.tween_property(_frame, "rotation:z", deg_to_rad(hung), 1.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void: _is_busy = false)
