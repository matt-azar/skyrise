extends PenthouseTerraceProp
## A round fire bowl. A long match lights it, and a brass cover puts it out.

const TOP := 0.52

var is_lit := false

var _flames: Array[MeshInstance3D] = []
var _embers: GPUParticles3D
var _light: OmniLight3D
var _crackle: AudioStreamPlayer3D
var _handle: Interactable
var _strength := 0.0
var _clock := 0.0


func _ready() -> void:
	remember()
	for i: int in 5:
		var angle := TAU * i / 5.0
		var card := QuadMesh.new()
		card.size = Vector2(0.5, 0.72)
		card.center_offset = Vector3(0, 0.34, 0)
		card.material = shaded("flame", {&"seed": i * 0.37, &"strength": 0.0})
		var tongue := part(card, Vector3(cos(angle) * 0.17, TOP - 0.02, sin(angle) * 0.17) if i < 4 else Vector3(0, TOP, 0))
		tongue.scale = Vector3.ONE * (0.8 if i < 4 else 1.15)
		tongue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flames.append(tongue)
	_embers = steam(Vector3(0, TOP + 0.15, 0), 0.2, 0.7, 14, 0.016, 1.0)
	var spark := StandardMaterial3D.new()
	spark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	spark.vertex_color_use_as_albedo = true
	spark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark.albedo_color = Color(2.4, 0.9, 0.25)
	(_embers.draw_pass_1 as QuadMesh).material = spark
	_light = lamp(Vector3(0, TOP + 0.55, 0), Color("ff9a4a"), 0.0, 6.5)
	_crackle = loop("loop_penthouse_terrace_fire", Vector3(0, TOP, 0), -4.0, 15.0)
	_handle = handle("", Vector3(1.0, 0.4, 1.0), Vector3(0, TOP + 0.02, 0), func(_player: Player) -> void: _burn(not is_lit))
	_burn(false, true)


func capture() -> Variant:
	return is_lit


func restore(state: Variant) -> void:
	_burn(bool(state), true)


func _burn(now: bool, instant := false) -> void:
	is_lit = now
	_handle.prompt = "Put out the fire" if now else "Light the fire"
	_embers.emitting = now
	_embers.visible = now
	if now:
		_crackle.play()
		set_process(true)
	else:
		_crackle.stop()
	if instant:
		_strength = 1.0 if now else 0.0
	else:
		sound("penthouse_terrace_match" if now else "door_close", Vector3(0, TOP, 0), -6.0 if now else -14.0, 1.0 if now else 1.6)
		fact("terrace_fire")
	_show()


func _process(delta: float) -> void:
	_clock += delta
	_strength = move_toward(_strength, 1.0 if is_lit else 0.0, delta * (0.7 if is_lit else 1.6))
	_show()
	if _strength == 0.0:
		set_process(false)


func _show() -> void:
	for flame: MeshInstance3D in _flames:
		flame.visible = _strength > 0.0
		((flame.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter(&"strength", _strength)
	_light.visible = _strength > 0.0
	_light.light_energy = _strength * (2.3 + 0.35 * sin(_clock * 11.0) * sin(_clock * 4.7) + 0.2 * sin(_clock * 23.0))
