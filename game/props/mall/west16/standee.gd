extends Prop
## Gino, life size, in cardboard. He answers when his hand is pressed.

const LINES: Array[String] = ["gino_1", "gino_2", "gino_3", "gino_4"]

var _next := 0
var _sway: Node3D
var _voice: Voice


func _ready() -> void:
	_sway = pivot(Vector3.ZERO)
	var look := StandardMaterial3D.new()
	look.albedo_texture = load("res://art/textures/mall_west16/gino.webp") as Texture2D
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	look.roughness = 0.6
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.92, 1.84)
	sheet.material = look
	part(sheet, Vector3(0, 0.95, 0), _sway)
	var back := look.duplicate() as StandardMaterial3D
	back.albedo_color = Color("6a5238")
	back.uv1_scale = Vector3(-1, 1, 1)
	back.uv1_offset = Vector3(1, 0, 0)
	var behind := part(sheet, Vector3(0, 0.95, -0.004), _sway)
	behind.material_override = back
	behind.rotation.y = PI
	_voice = Voice.add_to(self, Vector3(0, 1.6, 0.05))
	handle("Press his hand", Vector3(0.7, 1.7, 0.12), Vector3(0, 0.95, 0), func(_player: Player) -> void:
		sound("click", Vector3(0, 0.9, 0.05), -10.0)
		_voice.speak("mall_west16/" + LINES[_next])
		_next = (_next + 1) % LINES.size()
		var wobble := create_tween().set_trans(Tween.TRANS_SINE)
		for angle: float in [0.05, -0.035, 0.02, 0.0]:
			wobble.tween_property(_sway, "rotation:z", angle, 0.16))
