extends Prop
## A fog machine, which also holds the confetti cannon.

const SECONDS := 7.0

var _fog: CPUParticles3D
var _paper: CPUParticles3D
var _lit: MeshInstance3D


func _ready() -> void:
	QuizSet.join(self, &"quiz_fog_machine")
	handle("Run the fog machine", Vector3(0.6, 0.5, 0.4), Vector3(0, 0.25, 0), func(_player: Player) -> void: quiz_fog())
	_lit = ball(0.014, Vector3(0.18, 0.34, 0.155), "#4cff7a g2")
	_lit.hide()


func is_running() -> bool:
	return _fog != null and _fog.emitting


## Low fog over the stage floor, from under the board.
func quiz_fog() -> void:
	if is_running():
		return
	if _fog == null:
		_fog = _make_fog()
	sound("tv_quiz_fog", Vector3(0, 0.3, 0), -6.0)
	_lit.show()
	_fog.emitting = true
	get_tree().create_timer(SECONDS, false).timeout.connect(func() -> void:
		_fog.emitting = false
		_lit.hide())


func quiz_confetti() -> void:
	if _paper == null:
		_paper = _make_confetti()
	sound("tv_quiz_confetti", Vector3(0, 4, 0), 0.0)
	_paper.restart()


func _make_fog() -> CPUParticles3D:
	var made := CPUParticles3D.new()
	made.amount = 44
	made.lifetime = 9.0
	made.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	made.emission_box_extents = Vector3(2.2, 0.05, 0.3)
	made.direction = Vector3(0, 0, 1)
	made.spread = 28.0
	made.gravity = Vector3.ZERO
	made.initial_velocity_min = 0.5
	made.initial_velocity_max = 1.1
	made.damping_min = 0.04
	made.damping_max = 0.09
	made.scale_amount_min = 1.2
	made.scale_amount_max = 2.6
	made.scale_amount_curve = _curve([Vector2(0, 0.35), Vector2(1, 1.0)])
	made.angle_max = 360.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 0.6, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	made.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 0.6)
	var puff := GradientTexture2D.new()
	puff.width = 64
	puff.height = 64
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(0.5, 0.0)
	puff.gradient = Gradient.new()
	puff.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.16), Color(1, 1, 1, 0)])
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.albedo_color = Color("#e8c8a8") * 0.7
	paint.albedo_texture = puff
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.proximity_fade_enabled = true
	paint.proximity_fade_distance = 0.4
	quad.material = paint
	made.mesh = quad
	made.position = Vector3(0, 0.22, 1.7)
	made.emitting = false
	add_child(made)
	return made


func _make_confetti() -> CPUParticles3D:
	var made := CPUParticles3D.new()
	made.amount = 220
	made.lifetime = 7.0
	made.one_shot = true
	made.explosiveness = 0.85
	made.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	made.emission_box_extents = Vector3(4.5, 0.4, 2.5)
	made.direction = Vector3.DOWN
	made.spread = 40.0
	made.gravity = Vector3(0, -0.9, 0)
	made.initial_velocity_min = 0.2
	made.initial_velocity_max = 0.9
	made.angular_velocity_min = -260.0
	made.angular_velocity_max = 260.0
	made.particle_flag_rotate_y = true
	var tints := Gradient.new()
	tints.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	tints.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
	tints.colors = PackedColorArray([QuizSet.ORANGE, QuizSet.MUSTARD, Color("#57b9b4"), QuizSet.CREAM])
	made.color_initial_ramp = tints
	var paper := QuadMesh.new()
	paper.size = Vector2(0.05, 0.03)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.vertex_color_use_as_albedo = true
	paper.material = paint
	made.mesh = paper
	made.position = Vector3(1.0, 6.4, 4.5)
	add_child(made)
	return made


func _curve(points: Array[Vector2]) -> Curve:
	var made := Curve.new()
	for point: Vector2 in points:
		made.add_point(point)
	return made
