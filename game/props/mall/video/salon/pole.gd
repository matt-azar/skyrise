extends "res://game/props/mall/video/shop.gd"
## The striped pole by the door. It turns as long as the shop is open.

var _stripes: MeshInstance3D
var _on := true
var _paint: StandardMaterial3D
var _switch: Interactable


func _ready() -> void:
	var picture := Image.create_empty(64, 64, false, Image.FORMAT_RGB8)
	for y: int in 64:
		for x: int in 64:
			picture.set_pixel(x, y, [Color("f8f2e4"), Color("d86c9c"), Color("f8f2e4"), Color("1f8a86")][((x + y) / 16) % 4])
	picture.generate_mipmaps()
	_paint = StandardMaterial3D.new()
	_paint.albedo_texture = ImageTexture.create_from_image(picture)
	_paint.uv1_scale = Vector3(1, 2.2, 1)
	_paint.roughness = 0.25
	_paint.emission_enabled = true
	_paint.emission_texture = _paint.albedo_texture
	_paint.emission_energy_multiplier = 0.55
	var tube_ := CylinderMesh.new()
	tube_.top_radius = 0.07
	tube_.bottom_radius = 0.07
	tube_.height = 0.62
	tube_.material = _paint
	_stripes = part(tube_, Vector3(0, 0, 0.12))
	for y: float in [-0.36, 0.36]:
		lathe([Vector2(0, -0.05), Vector2(0.05, -0.045), Vector2(0.085, 0), Vector2(0.085, 0.03), Vector2(0, 0.05)], Vector3(0, y, 0.12), "chrome")
	ball(0.055, Vector3(0, 0.45, 0.12), "#fff4e0 r0.2 g0.8")
	box(Vector3(0.05, 0.6, 0.06), Vector3(0, 0, 0.03), "chrome")
	_switch = handle("Stop the pole", Vector3(0.24, 0.9, 0.24), Vector3(0, 0, 0.12), func(_player: Player) -> void:
		_on = not _on
		sound("mall_v_switch", Vector3.ZERO, -8.0)
		_switch.prompt = "Stop the pole" if _on else "Start the pole")


func _process(delta: float) -> void:
	if _on and is_near(14.0):
		_paint.uv1_offset.y = fmod(_paint.uv1_offset.y + delta * 0.22, 1.0)
