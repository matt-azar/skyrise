class_name HauntedFrontMoon
extends Prop
## The moon the builders hung for Adelaide: a globe on a chain high in the
## shaft. A switch by the notice board turns it on and off.

const GROUP := &"haunted_front_moon"
const PALE := Color(0.68, 0.79, 1.0)

@export var radius := 0.42

var lit := true

var _globe: MeshInstance3D
var _paint: StandardMaterial3D
var _light: OmniLight3D
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_paint = StandardMaterial3D.new()
	_paint.albedo_texture = load("res://art/textures/museum_moon/color.jpg") as Texture2D
	_paint.emission_enabled = true
	_paint.emission_texture = _paint.albedo_texture
	_paint.emission = Color.BLACK
	_paint.roughness = 1.0
	_globe = part(HauntedShapes.sphere(Vector3.ONE * radius * 2.0, _paint, 32), Vector3.ZERO)
	_globe.rotation = Vector3(0, 1.9, 0.2)
	_globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light = lamp(Vector3(0, -0.1, 0.55), PALE, 1.5, 11.0)
	_hum = loop("loop_haunted_front_moon", Vector3.ZERO, -26.0, 7.0)
	switch(true, true)


func switch(now: bool, instant := false) -> void:
	lit = now
	if not instant and now: # Takes a moment to warm up.
		for i: int in 3:
			_shine(0.3)
			await get_tree().create_timer(0.09).timeout
			_shine(0.04)
			await get_tree().create_timer(0.16).timeout
			if lit != now:
				return
	_shine(1.0 if now else 0.0)
	if now:
		_hum.play()
	else:
		_hum.stop()


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	switch(bool(state), true)
	get_tree().call_group(HauntedFrontMoonSwitch.GROUP, &"show_lit", lit)


func _shine(amount: float) -> void:
	_paint.emission_energy_multiplier = 0.85 * amount + 0.03
	_paint.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	_paint.emission = Color(1.0, 0.98, 0.92)
	_light.light_energy = 1.5 * amount
	_light.visible = amount > 0.0
