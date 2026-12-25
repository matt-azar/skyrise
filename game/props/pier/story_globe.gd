class_name PierStoryGlobe
extends Held
## The keepsake for a full card: the pier in a glass ball, under a snow of old tickets.

var _snow := CPUParticles3D.new()


func _init() -> void:
	super(&"pier_globe", "Snow globe", Vector3(0.09, 0.12, 0.09))
	verb = "Shake"
	pose = Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0.15, -0.21, -0.38))
	var body := MeshInstance3D.new()
	body.mesh = shape()
	add_child(body)
	var glass := MeshInstance3D.new()
	glass.mesh = Shapes.sphere(Vector3.ONE * 0.084, Blocks.material("#cfe4ea r0.03 a0.14"))
	glass.position.y = 0.074
	add_child(glass)
	var fleck := QuadMesh.new()
	fleck.size = Vector2(0.0032, 0.0022)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("e7d6a8")
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.emission_enabled = true
	paint.emission = Color("e7d6a8")
	paint.emission_energy_multiplier = 0.25
	fleck.material = paint
	_snow.mesh = fleck
	_snow.amount = 70
	_snow.lifetime = 2.6
	_snow.one_shot = true
	_snow.emitting = false
	_snow.explosiveness = 0.55
	_snow.local_coords = true
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_snow.emission_sphere_radius = 0.022
	_snow.position.y = 0.084
	_snow.direction = Vector3.UP
	_snow.spread = 180.0
	_snow.gravity = Vector3(0, -0.016, 0)
	_snow.initial_velocity_max = 0.012
	_snow.angular_velocity_max = 300.0
	add_child(_snow)
	on_use = func(player: Player) -> void:
		Sounds.play(self, "pier_story_shake", Vector3.ZERO, -12.0)
		_snow.restart()
		var tween := create_tween()
		for i: int in 6:
			tween.tween_property(self, "rotation:z", 0.3 * (1 - i % 2 * 2) * (1.0 - i / 6.0), 0.07)
		if randi() % 3 == 0:
			Captions.say(player, "There are paper tickets in it instead of snow.")


static func shape() -> Mesh:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0.044, 0), Vector2(0.044, 0.012), Vector2(0.038, 0.018), Vector2(0.034, 0.036), Vector2(0.0, 0.036)], Vector3.ZERO, "#5f4429 r0.5", Vector3.ZERO, 24)
	made.text("CLOUD PIER", 0.008, Vector3(0, 0.024, 0.037), "#d9b45c r0.4", "sign", Vector3(-10, 0, 0))
	made.box(Vector3(0.052, 0.003, 0.024), Vector3(0, 0.056, 0), "#8d8373 r0.9")
	for i: int in 6:
		made.cylinder(0.0012, 0.02, Vector3(-0.024 + i * 0.0096, 0.046, 0), "#5b4a36 r0.9", Vector3.ZERO, 6)
	made.lathe([Vector2(0.009, 0), Vector2(0.009, 0.008), Vector2(0.013, 0.009), Vector2(0.0, 0.017)], Vector3(-0.012, 0.057, 0), "#a8503f r0.7", Vector3.ZERO, 12)
	made.lathe([Vector2(0.004, 0), Vector2(0.003, 0.022), Vector2(0.004, 0.023), Vector2(0.0, 0.031)], Vector3(0.022, 0.057, 0), "#e4d9bd r0.7", Vector3.ZERO, 10)
	for i: int in 8: # The wheel
		made.box(Vector3(0.024, 0.0008, 0.0008), Vector3(0.007, 0.073, 0), "#4b9f97 r0.6", Vector3(0, 0, i * 22.5))
		var way := Vector3(cos(TAU * i / 8.0), sin(TAU * i / 8.0), 0) * 0.012
		made.ball(Vector3.ONE * 0.0038, Vector3(0.007, 0.073, 0) + way, "#c9a05a r0.6", Vector3.ZERO, 6)
	return made.build()
