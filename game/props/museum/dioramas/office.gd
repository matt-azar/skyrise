extends MuseumDiorama
## Office, Midtown. The museum's newest habitat. The specimen is not in it.

var _chair: Node3D
var _phone: Node3D
var _ringing := -1.0
var _tube: StandardMaterial3D
var _steam: GPUParticles3D
var _turned := false


func _init() -> void:
	title = "OFFICE, MIDTOWN"
	loop_id = "loop_museum_office"
	loop_db = -12.0
	act_label = "CALL"
	act_prompt = "Ring the telephone"
	hours = [["Working hours", 1.0, 0.0, 1.0, Color.WHITE], ["After hours", 0.45, 0.0, 0.12, Color("a8b8e0")], ["Off", 0.05, 0.0, 0.0, Color.WHITE]]


func _scene() -> void:
	var back := -deep + 0.08
	box(Vector3(wide, 0.04, deep - 0.05), Vector3(0, GROUND, -deep / 2.0), "carpet")
	box(Vector3(wide, 3.1, 0.03), Vector3(0, GROUND + 1.55, back), "#b9b6aa r0.9")
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.03, 3.1, deep - 0.05), Vector3(side * (wide / 2.0 - 0.02), GROUND + 1.55, -deep / 2.0), "#b9b6aa r0.9")
	box(Vector3(wide, 0.03, deep - 0.05), Vector3(0, 3.42, -deep / 2.0), "ceiling")
	box(Vector3(wide, 0.09, 0.05), Vector3(0, GROUND + 0.06, back + 0.02), "#4a4640 r0.6")
	# A window with nobody's favorite view, and its blinds.
	_backdrop = ShaderMaterial.new()
	_backdrop.shader = load("res://game/props/museum/dioramas/backdrop.gdshader")
	_backdrop.set_shader_parameter(&"painting", load(FOLDER + "window.jpg"))
	var view := QuadMesh.new()
	view.size = Vector2(1.7, 1.2)
	view.material = _backdrop
	part(view, Vector3(-0.95, 2.05, back + 0.02))
	for bar: Array in [[1.8, 0.06, 0.0, 0.62], [1.8, 0.06, 0.0, -0.62], [0.06, 1.3, -0.87, 0.0], [0.06, 1.3, 0.87, 0.0], [0.035, 1.24, 0.0, 0.0]]:
		box(Vector3(bar[0], bar[1], 0.06), Vector3(-0.95 + float(bar[2]), 2.05 + float(bar[3]), back + 0.04), "#d8d4c8 r0.6")
	for i: int in 13:
		box(Vector3(1.68, 0.003, 0.045), Vector3(-0.95, 2.62 - i * 0.042, back + 0.09), "#e0dccc r0.6").rotation.x = 0.35
	# The desk, side on, and what is on it.
	_model("metal_office_desk", Vector3(0.35, GROUND + 0.02, -0.74), 180.0)
	_chair = pivot(Vector3(0.45, GROUND + 0.02, -1.45))
	_chair.rotation.y = PI + 0.5
	_chair.add_child((load("res://game/props/generated/office_chair.tscn") as PackedScene).instantiate())
	for body: Node in _chair.find_children("*", "CollisionObject3D", true, false):
		(body as CollisionObject3D).collision_layer = 0
	for seat: Node in _chair.find_children("*", "Seat", true, false):
		seat.queue_free()
	Blocks.light_from_probes(_chair)
	var desk := GROUND + 0.02 + _desk_height
	_model("desk_lamp_arm_01", Vector3(1.12, desk + 0.09, -0.92), 200.0)
	_model("office_notepads", Vector3(-0.02, desk, -0.74), 180.0)
	var mug := Vector3(0.62, desk, -0.5)
	lathe([Vector2(0.036, 0), Vector2(0.04, 0.004), Vector2(0.04, 0.092), Vector2(0.035, 0.092), Vector2(0.035, 0.075)], mug, "#e8e4da r0.25")
	cylinder(0.035, 0.002, mug + Vector3(0, 0.076, 0), "#1c0f08 r0.1")
	tube([mug + Vector3(0.038, 0.075, 0), mug + Vector3(0.066, 0.068, 0), mug + Vector3(0.066, 0.034, 0), mug + Vector3(0.038, 0.024, 0)], 0.005, "#e8e4da r0.25")
	_make_steam(mug + Vector3(0, 0.1, 0))
	_make_phone(Vector3(0.82, desk, -0.62))
	_model("wall_clock", Vector3(0.95, 2.55, back + 0.02), 0.0)
	# A calendar, with every day so far crossed off.
	box(Vector3(0.36, 0.5, 0.008), Vector3(2.0, 2.0, back + 0.022), "#e8e2d0 r0.9")
	box(Vector3(0.36, 0.1, 0.01), Vector3(2.0, 2.2, back + 0.023), "#7a2a24 r0.8")
	words("TODAY", 0.06, Vector3(2.0, 2.2, back + 0.032), Color("f0e8d8"), "bold")
	for i: int in 30:
		words("x" if i < 29 else "o", 0.045, Vector3(1.86 + (i % 6) * 0.056, 2.1 - (i / 6) * 0.066, back + 0.032), Color("8a2a22") if i < 29 else Color("202020"), "hand")
	cylinder(0.13, 0.32, Vector3(-0.75, GROUND + 0.18, -1.35), "metal_dark")
	# A hat and an umbrella on the hooks, for the way home.
	box(Vector3(0.44, 0.07, 0.025), Vector3(-2.1, 2.2, back + 0.03), "wood")
	for side: float in [-0.12, 0.12]:
		cylinder(0.01, 0.07, Vector3(-2.1 + side, 2.2, back + 0.07), "museum_brass").rotation.x = PI / 2.0
	lathe([Vector2(0.15, 0), Vector2(0.155, 0.008), Vector2(0.09, 0.014), Vector2(0.088, 0.09), Vector2(0.07, 0.115), Vector2(0, 0.105)], Vector3(-2.22, 2.16, back + 0.06), "#3c362c r1").rotation.x = 1.25
	tube([Vector3(-1.98, 2.17, back + 0.09), Vector3(-1.98, 2.24, back + 0.09), Vector3(-1.95, 2.26, back + 0.09), Vector3(-1.92, 2.24, back + 0.09), Vector3(-1.92, 1.42, back + 0.09)], 0.01, "wood")
	lathe([Vector2(0.006, 0), Vector2(0.02, 0.1), Vector2(0.034, 0.5), Vector2(0.012, 0.62)], Vector3(-1.92, 1.42, back + 0.09), "#1c2430 r0.9")
	# A print of somewhere older.
	box(Vector3(0.62, 0.36, 0.02), Vector3(0.3, 2.0, back + 0.025), "museum_walnut")
	var print_paint := StandardMaterial3D.new()
	print_paint.albedo_texture = load(FOLDER + "hudson.jpg")
	print_paint.roughness = 0.5
	var picture := QuadMesh.new()
	picture.size = Vector2(0.56, 0.3)
	picture.material = print_paint
	part(picture, Vector3(0.3, 2.0, back + 0.037))
	# One fluorescent fixture.
	_tube = Blocks.paint("#f0f8ff g3").duplicate() as StandardMaterial3D
	box(Vector3(1.3, 0.05, 0.22), Vector3(0.3, 3.36, -0.95), "#d8d8d4 r0.4")
	for side: float in [-0.05, 0.05]:
		var light := CylinderMesh.new()
		light.top_radius = 0.014
		light.bottom_radius = 0.014
		light.height = 1.2
		light.material = _tube
		part(light, Vector3(0.3, 3.315, -0.95 + side)).rotation.z = PI / 2.0
	hidden_lamp(Vector3(0.3, 3.1, -0.85), "#e8f2ff", 1.5, 4.5)
	hidden_lamp(Vector3(-1.4, 2.9, -0.7), "#e0ecff", 0.7, 3.5)


const _desk_height := 0.79


func _live(_delta: float) -> void:
	var wobble := 1.0
	var beat := fmod(time, 11.0)
	if beat < 0.5 and hour == 0:
		wobble = 0.45 if int(beat * 24.0) % 3 == 0 else 1.0
	_tube.emission_energy_multiplier = 3.0 * wobble if hour == 0 else 0.0
	lamps[0].light_energy = _strengths[0] * float(hours[hour][3]) * wobble
	if _ringing < 0.0:
		return
	var gone := time - _ringing
	_phone.position.x = 0.82 + (sin(time * 90.0) * 0.0015 if fmod(gone, 3.0) < 1.6 and gone < 7.6 else 0.0)
	if gone > 7.6 and not _turned:
		# Nobody answers, so nobody turned the chair.
		_turned = true
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_chair, "rotation:y", _chair.rotation.y + (1.1 if _chair.rotation.y < 4.0 else -1.1), 2.4)
	if gone > 11.0:
		_ringing = -1.0


func _act() -> void:
	if _ringing >= 0.0:
		return
	_ringing = time
	_turned = false
	sound("museum_phone", Vector3(0.82, 1.1, -0.6), -2.0)


func _model(id: String, at: Vector3, yaw: float) -> Node3D:
	var made := (load("res://art/models/%s/%s.gltf" % [id, id]) as PackedScene).instantiate() as Node3D
	made.position = at
	made.rotation_degrees.y = yaw
	add_child(made)
	Blocks.light_from_probes(made)
	return made


func _make_phone(at: Vector3) -> void:
	_phone = pivot(at)
	_phone.rotation.y = 0.5
	rounded(Vector3(0.17, 0.05, 0.19), 0.015, Vector3(0, 0.03, 0), "#1c1b1a r0.25", _phone)
	rounded(Vector3(0.12, 0.05, 0.09), 0.015, Vector3(0, 0.07, -0.03), "#1c1b1a r0.25", _phone)
	cylinder(0.04, 0.01, Vector3(0, 0.06, 0.045), "#d8d0b8 r0.3", _phone)
	rounded(Vector3(0.21, 0.025, 0.035), 0.01, Vector3(0, 0.115, -0.03), "#1c1b1a r0.25", _phone)
	for side: float in [-1.0, 1.0]:
		cylinder(0.026, 0.03, Vector3(side * 0.09, 0.1, -0.03), "#1c1b1a r0.25", _phone)


func _make_steam(at: Vector3) -> void:
	_steam = GPUParticles3D.new()
	_steam.amount = 14
	_steam.lifetime = 2.6
	_steam.preprocess = 2.6
	_steam.position = at
	_steam.visibility_aabb = AABB(Vector3(-0.15, 0, -0.15), Vector3(0.3, 0.45, 0.3))
	var way := ParticleProcessMaterial.new()
	way.direction = Vector3.UP
	way.spread = 9.0
	way.initial_velocity_min = 0.05
	way.initial_velocity_max = 0.09
	way.gravity = Vector3.ZERO
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	way.emission_sphere_radius = 0.015
	way.scale_min = 0.6
	way.scale_max = 1.6
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.13), Color(1, 1, 1, 0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	var fading := GradientTexture1D.new()
	fading.gradient = ramp
	way.color_ramp = fading
	_steam.process_material = way
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * 0.07
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.albedo_texture = soft_dot()
	puff.material = paint
	_steam.draw_pass_1 = puff
	add_child(_steam)
