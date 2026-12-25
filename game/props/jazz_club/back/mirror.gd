class_name LullBackMirror
extends TvMirror
## A looking glass to write on in lipstick. It mirrors the room's reflection probe only,
## which costs nothing, and never draws the room a second time.


func _ready() -> void:
	var glass := ShaderMaterial.new()
	glass.shader = preload("mirror.gdshader")
	_glass = glass
	_ink = Image.create_empty(roundi(size.x * INK_DOTS), roundi(size.y * INK_DOTS), false, Image.FORMAT_RGBA8)
	_ink_texture = ImageTexture.create_from_image(_ink)
	_glass.set_shader_parameter(&"ink", _ink_texture)
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = _glass
	mesh = quad
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
