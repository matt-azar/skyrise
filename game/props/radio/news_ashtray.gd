extends Prop
## A cigarette nobody lit. Put it out and it will be going again later.

const RELIGHTS := 35.0

var lit := true

var _smoke: CPUParticles3D
var _ember: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	_ember = ball(0.0045, Vector3(0.052, 0.036, 0.012), "#ff6a20 g2.5")
	_smoke = CPUParticles3D.new()
	_smoke.position = Vector3(0.052, 0.042, 0.012)
	_smoke.amount = 14
	_smoke.lifetime = 3.2
	_smoke.direction = Vector3.UP
	_smoke.spread = 4.0
	_smoke.gravity = Vector3(0.01, 0.02, 0.006)
	_smoke.initial_velocity_min = 0.1
	_smoke.initial_velocity_max = 0.13
	_smoke.scale_amount_min = 0.5
	_smoke.scale_amount_max = 1.0
	var fade := Gradient.new()
	fade.set_color(0, Color(0.95, 0.93, 0.88, 0.22))
	fade.set_color(1, Color(0.95, 0.93, 0.88, 0.0))
	_smoke.color_ramp = fade
	var puff := QuadMesh.new()
	puff.size = Vector2(0.03, 0.05)
	var haze := StandardMaterial3D.new()
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	haze.vertex_color_use_as_albedo = true
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color.WHITE)
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	haze.albedo_texture = soft
	puff.material = haze
	_smoke.mesh = puff
	_smoke.visibility_range_end = 7.0
	add_child(_smoke)
	_handle = handle("Put out the cigarette", Vector3(0.18, 0.1, 0.18), Vector3(0, 0.04, 0), _use)


func _use(_player: Player) -> void:
	if not lit:
		Captions.say(self, "Out. Still warm.")
		return
	_set_lit(false)
	sound("radio_squelch", Vector3.ZERO, -24.0, 0.6)
	await get_tree().create_timer(RELIGHTS, false).timeout
	_set_lit(true)


func _set_lit(now: bool) -> void:
	lit = now
	_smoke.emitting = now
	_ember.visible = now
	_handle.prompt = "Put out the cigarette" if now else "Look at the ashtray"
