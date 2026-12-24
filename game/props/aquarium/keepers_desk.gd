extends Prop
## The desk in the pump room: a log somebody keeps up, and a mug that is still hot.


func _ready() -> void:
	for note: Array in [["Log", "aquarium_keepers/pump_log", Vector3(-0.2, 0.782, 0.12), 0.12]]:
		var paper := Document.new()
		paper.name = note[0]
		paper.text = note[1]
		paper.position = note[2]
		paper.rotation.y = note[3]
		add_child(paper)
	var mug := handle("Feel the mug", Vector3(0.12, 0.13, 0.12), Vector3(-0.51, 0.84, -0.1), func(_player: Player) -> void:
		sound("click", Vector3(-0.51, 0.8, -0.1), -14.0, 0.6)
		Captions.say(self, "Tea. Still hot."))
	mug.name = "Mug"
	var box_handle := handle("Look in the toolbox", Vector3(0.24, 0.24, 0.16), Vector3(-0.1, 0.88, -0.2), func(_player: Player) -> void:
		sound("aquarium_hatch", Vector3(-0.1, 0.88, -0.2), -10.0, 1.5)
		Captions.say(self, "One wrench. Everything else signed out to Night."))
	box_handle.name = "Toolbox"
	add_child(Steam.new(Vector3(-0.52, 0.87, -0.1)))


## A little steam, only drawn from close by.
class Steam extends CPUParticles3D:
	func _init(at: Vector3) -> void:
		name = "Steam"
		position = at
		amount = 7
		lifetime = 2.4
		preprocess = 2.0
		emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		emission_sphere_radius = 0.018
		direction = Vector3.UP
		spread = 12.0
		gravity = Vector3.ZERO
		initial_velocity_min = 0.03
		initial_velocity_max = 0.06
		scale_amount_min = 0.6
		scale_amount_max = 1.3
		visibility_range_end = 6.0
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
		fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.09), Color(1, 1, 1, 0)])
		color_ramp = fade
		var puff := QuadMesh.new()
		puff.size = Vector2(0.05, 0.07)
		var soft := StandardMaterial3D.new()
		soft.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		soft.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		soft.vertex_color_use_as_albedo = true
		var blob := GradientTexture2D.new()
		blob.width = 32
		blob.height = 32
		blob.fill = GradientTexture2D.FILL_RADIAL
		blob.fill_from = Vector2(0.5, 0.5)
		blob.fill_to = Vector2(0.5, 0.0)
		var round_fade := Gradient.new()
		round_fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
		blob.gradient = round_fade
		soft.albedo_texture = blob
		puff.material = soft
		mesh = puff
