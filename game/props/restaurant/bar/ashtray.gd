extends Prop
## An ashtray with one cigarette in it. Stub it out, and by the time anybody looks again
## somebody has lit another.

var is_lit := true

var _ember: MeshInstance3D
var _smoke: GPUParticles3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var stick := pivot(Vector3(0.04, 0.024, 0.0))
	stick.rotation = Vector3(0, 0.5, PI / 2.0 + 0.18)
	cylinder(0.0038, 0.05, Vector3(0, -0.012, 0), "#f0eadc r0.9", stick)
	cylinder(0.0039, 0.018, Vector3(0, -0.044, 0), "#c9a24e r0.6", stick)
	_ember = cylinder(0.0036, 0.005, Vector3(0, 0.0155, 0), "#ff6a28 r0.8 g1.6", stick)
	for i: int in 6:
		cylinder(0.004, 0.003, Vector3(cos(i * 2.4) * 0.006 * i * 0.8, 0.009, sin(i * 2.4) * 0.006 * i * 0.8), "#a7a39a r1")
	_smoke = GPUParticles3D.new()
	_smoke.amount = 14
	_smoke.lifetime = 3.5
	_smoke.position = Vector3(0.014, 0.034, 0.008)
	_smoke.visibility_aabb = AABB(Vector3(-0.2, 0, -0.2), Vector3(0.4, 0.6, 0.4))
	_smoke.visibility_range_end = 6.0
	var drift := ParticleProcessMaterial.new()
	drift.direction = Vector3.UP
	drift.spread = 4.0
	drift.gravity = Vector3.ZERO
	drift.initial_velocity_min = 0.07
	drift.initial_velocity_max = 0.09
	drift.scale_min = 0.6
	drift.scale_max = 1.6
	drift.turbulence_enabled = true
	drift.turbulence_noise_strength = 0.06
	_smoke.process_material = drift
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * 0.016
	var haze := StandardMaterial3D.new()
	haze.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.albedo_color = Color(0.8, 0.82, 0.85, 0.09)
	haze.albedo_texture = _puff()
	sheet.material = haze
	_smoke.draw_pass_1 = sheet
	add_child(_smoke)
	_handle = handle("", Vector3(0.15, 0.08, 0.15), Vector3(0, 0.04, 0), func(_player: Player) -> void:
		if not is_lit:
			Captions.say(self, "Out. Somebody will see to that.")
			return
		is_lit = false
		sound("hotel_snuff", Vector3.ZERO, -16.0)
		Captions.say(self, "Nobody's. Nobody is a light smoker.")
		_show()
		_light_again())
	_show()


func _puff() -> GradientTexture2D:
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.width = 32
	soft.height = 32
	return soft


func _light_again() -> void:
	await get_tree().create_timer(12.0, false).timeout
	var restaurant := Personne.of(self)
	if restaurant != null:
		restaurant.when_unseen(self, Vector3.UP * 0.05, func() -> void:
			if not is_lit:
				is_lit = true
				sound("hotel_match", Vector3.ZERO, -24.0)
				_show())


func _show() -> void:
	_ember.visible = is_lit
	_smoke.emitting = is_lit
	_handle.prompt = "Stub out the cigarette" if is_lit else "Look at the ashtray"


func capture() -> Variant:
	return is_lit


func restore(state: Variant) -> void:
	is_lit = bool(state)
	_show()
	if not is_lit:
		_light_again()
