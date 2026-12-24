extends Prop
## The salon's gas fire. The marble, the logs and the grate are the prop's boxes.

const LIGHT := 2.6

var is_lit := true

var _flames: Array[ShaderMaterial] = []
var _cards: Array[MeshInstance3D] = []
var _embers: StandardMaterial3D
var _light: OmniLight3D
var _crackle: AudioStreamPlayer3D
var _valve: Node3D
var _handle: Interactable
var _strength := 1.0
var _tween: Tween


func _ready() -> void:
	remember()
	var shader := load("res://game/props/penthouse/salon_flame.gdshader") as Shader
	for card: Array in [[1.0, 0.62, 0.17, 5.0], [0.8, 0.5, 0.25, 4.0], [0.95, 0.34, 0.34, 7.0]]:
		var quad := QuadMesh.new()
		quad.size = Vector2(card[0], card[1])
		var fire := ShaderMaterial.new()
		fire.shader = shader
		fire.set_shader_parameter(&"seed", float(card[2]) * 10.0)
		fire.set_shader_parameter(&"tongues", card[3])
		quad.material = fire
		_flames.append(fire)
		_cards.append(part(quad, Vector3(0, 0.19 + float(card[1]) / 2.0, card[2])))
	_embers = StandardMaterial3D.new()
	_embers.albedo_color = Color("20130c")
	_embers.emission = Color("ff5a18")
	_embers.emission_enabled = true
	for i: int in 14:
		ball(0.02 + 0.012 * absf(sin(i * 5.1)), Vector3(sin(i * 2.7) * 0.4, 0.175, 0.22 + cos(i * 1.9) * 0.08), "pent_brass").material_override = _embers
	_light = lamp(Vector3(0, 0.55, 0.75), Color("ff9a4a"), LIGHT, 7.0)
	_crackle = loop("loop_penthouse_fire", Vector3(0, 0.4, 0.3), 4.0, 14.0)
	# The key in the right-hand pier.
	cylinder(0.035, 0.012, Vector3(1.22, 0.42, 0.505), "pent_brass").rotation.x = PI / 2.0
	_valve = pivot(Vector3(1.22, 0.42, 0.52))
	cylinder(0.008, 0.05, Vector3(0, 0, 0.02), "pent_brass", _valve).rotation.x = PI / 2.0
	rounded(Vector3(0.075, 0.024, 0.012), 0.005, Vector3(0, 0, 0.045), "pent_brass", _valve)
	words("GAS", 0.022, Vector3(1.22, 0.365, 0.503), Color("d8b060"), "deco")
	_handle = handle("", Vector3(0.2, 0.24, 0.12), Vector3(1.22, 0.42, 0.56), func(_player: Player) -> void: light(not is_lit))
	_show()


func capture() -> Variant:
	return is_lit


func restore(state: Variant) -> void:
	is_lit = bool(state)
	_show()


## Turns the gas on or off, the way a hand would.
func light(now: bool) -> void:
	is_lit = now
	_handle.prompt = "Turn off the gas" if now else "Light the fire"
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_valve, ^"rotation:z", PI / 2.0 if now else 0.0, 0.3)
	if now:
		sound("penthouse_fire_light", Vector3(0, 0.3, 0.3), -2.0)
		_tween.tween_method(_burn, _strength, 1.0, 0.9)
		_tween.tween_callback(_crackle.play)
	else:
		_crackle.stop()
		_tween.tween_method(_burn, _strength, 0.0, 0.5)


func _show() -> void:
	_handle.prompt = "Turn off the gas" if is_lit else "Light the fire"
	_valve.rotation.z = PI / 2.0 if is_lit else 0.0
	_burn(1.0 if is_lit else 0.0)
	if is_lit:
		FloorManager.when_complete(_crackle.play)
	else:
		_crackle.stop()


func _burn(strength: float) -> void:
	_strength = strength
	for i: int in _flames.size():
		_flames[i].set_shader_parameter(&"strength", strength)
		_cards[i].visible = strength > 0.01
	_embers.emission_energy_multiplier = 3.0 * strength
	_light.visible = strength > 0.01
	set_process(strength > 0.01)


func _process(_delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	_light.light_energy = LIGHT * _strength * (1.0 + 0.09 * sin(time * 7.3) + 0.07 * sin(time * 11.9 + 1.0) + 0.05 * sin(time * 23.0))
