extends Prop
## Steam over something hot.


func _ready() -> void:
	var steam := CPUParticles3D.new()
	steam.amount = 10
	steam.lifetime = 2.4
	steam.direction = Vector3.UP
	steam.spread = 12.0
	steam.gravity = Vector3(0, 0.05, 0)
	steam.initial_velocity_min = 0.1
	steam.initial_velocity_max = 0.2
	steam.scale_amount_min = 0.05
	steam.scale_amount_max = 0.13
	var puff := QuadMesh.new()
	var mist := StandardMaterial3D.new()
	mist.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mist.albedo_color = Color(0.8, 0.7, 0.55, 0.05)
	var round := GradientTexture2D.new()
	round.fill = GradientTexture2D.FILL_RADIAL
	round.fill_from = Vector2(0.5, 0.5)
	round.fill_to = Vector2(0.5, 0.0)
	round.gradient = Gradient.new()
	round.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	mist.albedo_texture = round
	puff.material = mist
	steam.mesh = puff
	steam.visibility_range_end = 12.0
	add_child(steam)
