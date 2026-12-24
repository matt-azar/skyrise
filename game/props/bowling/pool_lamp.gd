class_name PoolLamp
extends Prop
## Three shades on a brass bar, hung low over the middle of a pool table.
## The origin is on the ground.

const SHADES := 0.66 # Between one shade and the next.

@export var ceiling := 3.4
## From the ceiling down to the rims.
@export var drop := 1.7

var on := true

var _bulbs: Array[MeshInstance3D] = []
var _linings: Array[MeshInstance3D] = []
var _lights: Array[SpotLight3D] = []
var _body: Node3D
var _chain: Node3D


func _ready() -> void:
	remember()
	# Everything hangs from here, so that a pull on the chain can rock it.
	_body = pivot(Vector3(0, ceiling, 0))
	var rim := -drop
	var bar := rim + 0.36
	lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.075, -0.012), Vector2(0.05, -0.03), Vector2(0, -0.034)], Vector3(0.42, 0, 0), "#b08a3c r0.28 m1", _body)
	lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.075, -0.012), Vector2(0.05, -0.03), Vector2(0, -0.034)], Vector3(-0.42, 0, 0), "#b08a3c r0.28 m1", _body)
	for x: float in [-0.42, 0.42]:
		tube([Vector3(x, -0.02, 0), Vector3(x, bar, 0)], 0.007, "#b08a3c r0.28 m1", _body)
		ball(0.017, Vector3(x, bar, 0), "#b08a3c r0.28 m1", _body)
	tube([Vector3(-SHADES - 0.12, bar, 0), Vector3(SHADES + 0.12, bar, 0)], 0.013, "#3d1f10 r0.36", _body)
	for x: float in [-SHADES - 0.12, SHADES + 0.12]:
		ball(0.021, Vector3(x, bar, 0), "#b08a3c r0.28 m1", _body)
	for i: int in 3:
		var at := Vector3((i - 1) * SHADES, rim, 0)
		cylinder(0.006, 0.14, at + Vector3.UP * 0.29, "#b08a3c r0.28 m1", _body)
		lathe([Vector2(0.026, 0.23), Vector2(0.03, 0.2), Vector2(0.045, 0.19)], at, "#b08a3c r0.28 m1", _body)
		lathe([Vector2(0.2, 0.0), Vector2(0.2, 0.006), Vector2(0.17, 0.055), Vector2(0.11, 0.115), Vector2(0.055, 0.165), Vector2(0.043, 0.195), Vector2(0, 0.2)],
				at, "#d4622a r0.3" if i == 1 else "#1d6b6e r0.3", _body)
		lathe([Vector2(0.201, 0.012), Vector2(0.204, 0.006), Vector2(0.201, 0), Vector2(0.196, 0.002)], at, "#b08a3c r0.28 m1", _body)
		_linings.append(lathe([Vector2(0, 0.188), Vector2(0.04, 0.186), Vector2(0.053, 0.158), Vector2(0.108, 0.108), Vector2(0.168, 0.049), Vector2(0.197, 0.001)], at, "#efe2c6 r0.5", _body))
		_bulbs.append(ball(0.034, at + Vector3.UP * 0.095, "#fff1d8 r0.4", _body))
	for x: float in [-0.62, 0.62]:
		var light := SpotLight3D.new()
		light.position = Vector3(x, rim + 0.05, 0)
		light.rotation.x = -PI / 2.0
		light.spot_angle = 64.0
		light.spot_angle_attenuation = 0.7
		light.spot_range = 2.9
		light.light_color = Color("ffcf93")
		light.light_energy = 2.4
		light.shadow_enabled = true
		light.shadow_blur = 1.6
		light.light_size = 0.03
		light.light_bake_mode = Light3D.BAKE_DISABLED
		light.distance_fade_enabled = true
		light.distance_fade_begin = 16.0
		light.distance_fade_shadow = 9.0
		light.distance_fade_length = 4.0
		_body.add_child(light)
		_lights.append(light)
	_chain = pivot(Vector3(0.18, bar, 0.0), _body)
	tube([Vector3.ZERO, Vector3(0, -0.42, 0)], 0.0022, "#b08a3c r0.28 m1", _chain)
	ball(0.011, Vector3(0, -0.425, 0), "#efe2c6 r0.4", _chain)
	handle("Pull the chain", Vector3(0.16, 0.5, 0.16), Vector3(0.18, ceiling + bar - 0.24, 0), func(_player: Player) -> void: pull())
	_show()


func pull() -> void:
	on = not on
	sound("bowling_pull_chain", Vector3(0.18, ceiling - drop, 0), -4.0)
	var tween := create_tween()
	tween.tween_property(_chain, "position:y", _chain.position.y - 0.02, 0.07)
	tween.tween_property(_chain, "position:y", _chain.position.y, 0.12)
	var swing := create_tween()
	for i: int in 6:
		swing.tween_property(_body, "rotation:x", 0.012 * pow(0.6, i) * (1.0 if i % 2 == 0 else -1.0), 0.45).set_trans(Tween.TRANS_SINE)
	swing.tween_property(_body, "rotation:x", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	_show()


func capture() -> bool:
	return on


func restore(state: bool) -> void:
	on = state
	_show()


func _show() -> void:
	for light: SpotLight3D in _lights:
		light.visible = on
	for lining: MeshInstance3D in _linings:
		lining.material_override = Blocks.material("#ffdca6 r0.6 g0.85" if on else "#efe2c6 r0.5")
	for bulb: MeshInstance3D in _bulbs:
		bulb.material_override = Blocks.material("#fff1d8 r0.4 g5" if on else "#fff1d8 r0.4")
