extends Prop
## The mountains: painted layers in a frame on the fence, a few lights among
## them, and one pair of headlights on the pass.

var _car: MeshInstance3D
var _sign: MeshInstance3D
var _time := 0.0


func _ready() -> void:
	var image := load("res://art/textures/reststop/vista.png") as Texture2D
	for layer: int in 4:
		var quad := QuadMesh.new()
		quad.size = Vector2(1.5, 0.5)
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_texture = image
		paint.albedo_color = Color(0.62, 0.62, 0.62)
		paint.uv1_scale = Vector3(1, 0.25, 1)
		paint.uv1_offset = Vector3(0, layer * 0.25, 0)
		paint.disable_fog = true
		if layer > 0:
			paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			paint.alpha_scissor_threshold = 0.5
		quad.material = paint
		part(quad, Vector3(0, 1.32, -0.05 + layer * 0.028)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i: int in 9:
		_dot(Vector3(sin(i * 5.3) * 0.62, 1.18 + 0.05 * absf(sin(i * 2.1)), 0.042), 0.0035, "#ffd890 g2")
	_sign = _dot(Vector3(0.33, 1.205, 0.044), 0.006, "#ff5a1e g3")
	_car = _dot(Vector3(0, 1.2, 0.043), 0.005, "#fff4d8 g4")


func _dot(at: Vector3, size: float, paint: String) -> MeshInstance3D:
	var dot := box(Vector3(size, size, 0.001), at, paint)
	dot.visibility_range_end = 0.0
	return dot


func _process(delta: float) -> void:
	_time += delta
	var way := fmod(_time / 46.0, 1.0)
	_car.position.x = lerpf(-0.6, 0.6, way)
	_car.position.y = 1.245 + 0.035 * sin(way * 9.0)
	_car.visible = sin(way * 40.0) > -0.7
	_sign.visible = fmod(_time, 3.1) < 2.9
