extends Prop
## The fireplace in The Long Hour. A match lights it, from the box on the
## mantel or the one on the bar.

const HEARTH := Vector3(0, 0.12, 0.17)

var lit := false

var _fire: Node3D
var _glow: OmniLight3D
var _crackle: AudioStreamPlayer3D
var _handle: Interactable
var _embers: StandardMaterial3D
var _heat := 0.0
var _clock := 0.0


func _ready() -> void:
	remember()
	_embers = StandardMaterial3D.new()
	_embers.albedo_color = Color("2c1b12")
	_embers.roughness = 0.95
	_embers.emission_enabled = true
	_embers.emission = Color(1.0, 0.3, 0.06)
	_embers.emission_energy_multiplier = 0.0
	for log_at: Array in [[Vector3(-0.02, 0.05, -0.05), Vector3(0, 0.12, PI / 2.0), 0.05, 0.62], [Vector3(0.03, 0.05, 0.07), Vector3(0, -0.15, PI / 2.0), 0.045, 0.58], [Vector3(0, 0.13, 0.01), Vector3(0.1, 0.5, PI / 2.0 + 0.12), 0.042, 0.54]]:
		var piece := cylinder(log_at[2], log_at[3], HEARTH + (log_at[0] as Vector3), "#4a3222 r0.95")
		piece.rotation = log_at[1]
		piece.material_override = _embers
	_fire = pivot(HEARTH + Vector3(0, 0.03, 0))
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/hotel/bar_fire.gdshader")
	for i: int in 3:
		var sheet := QuadMesh.new()
		sheet.size = Vector2(0.68 - i * 0.08, 0.56 - i * 0.05)
		sheet.material = paint
		var flame := part(sheet, Vector3((i - 1) * 0.05, 0.25, -0.07 + i * 0.075), _fire)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow = lamp(Vector3(0, 0.55, 0.75), Color(1.0, 0.55, 0.24), 0.0, 3.9)
	_crackle = loop("loop_hotel_fire", HEARTH, -8.0, 12.0)
	_handle = handle("", Vector3(0.96, 0.74, 0.1), Vector3(0, 0.42, 0.36), _on_used)
	# A box of matches on the mantel, for anyone without one.
	var spare := Node3D.new()
	spare.position = Vector3(0.42, 1.24, 0.36)
	spare.rotation.y = -0.4
	add_child(spare)
	HotelMatches.build(spare)
	handle("Take a box of matches", Vector3(0.12, 0.08, 0.1), Vector3(0.42, 1.27, 0.36), func(player: Player) -> void: HotelMatches.give(player))
	_set_lit(false)
	_fire.hide()


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	_set_lit(bool(state))
	_heat = 1.0 if lit else 0.0


func _on_used(_player: Player) -> void:
	if lit:
		sound("hotel_snuff", HEARTH, -6.0, 0.5)
		_set_lit(false)
	elif Hands.has(self, "matches"):
		sound("hotel_match", HEARTH, -6.0)
		_set_lit(true)
	else:
		Captions.say(self, "It is laid and ready. The matches are on the mantel.")


func _set_lit(now: bool) -> void:
	lit = now
	_handle.prompt = "Bank the fire" if now else "Light the fire"
	set_process(true)
	if now:
		_crackle.play()
	else:
		_crackle.stop()


func _process(delta: float) -> void:
	_heat = move_toward(_heat, 1.0 if lit else 0.0, delta * (0.45 if lit else 0.7))
	_clock += delta
	_fire.visible = _heat > 0.02
	_fire.scale = Vector3(lerpf(0.7, 1.0, _heat), maxf(_heat, 0.02), 1)
	var flicker := 0.85 + 0.09 * sin(_clock * 11.0) + 0.06 * sin(_clock * 17.3 + 1.0) + 0.06 * sin(_clock * 4.1)
	_glow.light_energy = 1.5 * _heat * flicker
	_glow.visible = _heat > 0.02
	_embers.emission_energy_multiplier = _heat * 0.35 * flicker
	if not lit and _heat <= 0.0:
		set_process(false)
		return
	var camera := get_viewport().get_camera_3d()
	if camera != null and _heat >= 1.0 and camera.global_position.distance_squared_to(global_position) > 400.0:
		set_process(false) # Nobody sees it flicker from here.
		_resume()


func _resume() -> void:
	while is_inside_tree() and not is_processing():
		await get_tree().create_timer(0.6, false).timeout
		if not is_inside_tree():
			return
		var camera := get_viewport().get_camera_3d()
		if camera != null and camera.global_position.distance_squared_to(global_position) < 380.0:
			set_process(true)
