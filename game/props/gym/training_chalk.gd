extends Prop
## A bowl of chalk. Dry hands forgive a lot, for about a minute.

var _puff: CPUParticles3D


func _ready() -> void:
	_puff = CPUParticles3D.new()
	_puff.emitting = false
	_puff.one_shot = true
	_puff.amount = 26
	_puff.lifetime = 1.6
	_puff.explosiveness = 0.92
	_puff.direction = Vector3.UP
	_puff.spread = 70.0
	_puff.initial_velocity_min = 0.15
	_puff.initial_velocity_max = 0.5
	_puff.gravity = Vector3(0, -0.12, 0)
	_puff.damping_min = 0.5
	_puff.damping_max = 0.9
	_puff.scale_amount_min = 0.5
	_puff.scale_amount_max = 1.3
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0.35))
	fade.add_point(Vector2(1, 1))
	_puff.scale_amount_curve = fade
	var thin := Gradient.new()
	thin.set_color(0, Color(1, 1, 1, 0.2))
	thin.set_color(1, Color(1, 1, 1, 0))
	_puff.color_ramp = thin
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.2
	var dust := StandardMaterial3D.new()
	dust.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dust.vertex_color_use_as_albedo = true
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color.WHITE)
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	dust.albedo_texture = soft
	quad.material = dust
	_puff.mesh = quad
	_puff.position = Vector3(0, 0.98, 0.05)
	add_child(_puff)
	handle("Chalk your hands", Vector3(0.4, 0.3, 0.4), Vector3(0, 0.9, 0), func(_player: Player) -> void:
		GymLift.chalked_until = Time.get_ticks_msec() + int(GymLift.CHALK_SECONDS * 1000)
		_puff.restart()
		sound("gym_training_chalk", Vector3(0, 0.95, 0), -6.0)
		Captions.say(self, "Dry hands. The bar will forgive you for a minute."))
