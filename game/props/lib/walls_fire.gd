class_name LibWallsFire
extends Prop
## Augusta's fire. It is always low and never out, and it takes a log.

const FULL := 1.35
const LOW := 0.8

var _blaze := LOW
var _light: OmniLight3D
var _flames: Array[ShaderMaterial] = []


func _ready() -> void:
	for i: int in 3:
		var sheet := QuadMesh.new()
		sheet.size = Vector2(0.56 - i * 0.1, 0.5)
		var look := ShaderMaterial.new()
		look.shader = load("res://game/props/hotel/hearth_flame.gdshader") as Shader
		look.set_shader_parameter(&"seed", i * 4.3 + 7.0)
		look.set_shader_parameter(&"tongues", 6.0 - i)
		sheet.material = look
		var flame := part(sheet, Vector3((i - 1) * 0.09, 0.52, 0.0 + i * 0.04))
		flame.rotation.y = (i - 1) * 0.35
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flames.append(look)
	for i: int in 3:
		var log_of_wood := cylinder(0.042 - i * 0.005, 0.5 - i * 0.07, Vector3((i - 1) * 0.04, 0.29 + i * 0.05, 0.02 + (i % 2) * 0.06), "#2a1c14 r0.95")
		log_of_wood.rotation = Vector3(0, (i - 1) * 0.3, PI / 2.0)
	for i: int in 16:
		var ember := ball(0.022 + 0.01 * absf(sin(i * 5.1)), Vector3(sin(i * 2.7) * 0.22, 0.27, 0.03 + cos(i * 1.9) * 0.07), "#ff5a18 r0.9 g1.8" if i % 2 == 0 else "#1a1412 r0.9")
		ember.scale.y = 0.7
	words("STAY AS LONG AS YOU LIKE", 0.026, Vector3(0, 1.12, 0.173), Color("d9b566"), "serif_bold").visibility_range_end = 9.0
	_light = lamp(Vector3(0, 0.62, 0.55), Color("ff9a48"), 1.0, 4.4)
	loop("loop_hotel_lib_fire", Vector3(0, 0.4, 0.1), -10.0, 9.0).play()
	handle("Put a log on the fire", Vector3(0.84, 0.8, 0.3), Vector3(0, 0.55, 0.18), func(_player: Player) -> void:
		sound("hotel_lib_log", Vector3(0, 0.3, 0.1), -6.0, 1.1)
		create_tween().tween_property(self, ^"_blaze", FULL, 1.4).set_trans(Tween.TRANS_SINE))
	var clock := Timer.new()
	clock.wait_time = 0.5
	clock.autostart = true
	clock.timeout.connect(func() -> void:
		var near := LibWallsKit.player_near(self, 10.0)
		_light.visible = near
		set_process(near))
	add_child(clock)
	set_process(false)


func _process(delta: float) -> void:
	_blaze = move_toward(_blaze, LOW, delta * 0.012)
	var time := Time.get_ticks_msec() / 1000.0
	_light.light_energy = _blaze * (1.0 + 0.1 * sin(time * 9.0) + 0.08 * sin(time * 14.3 + 1.0) + 0.05 * sin(time * 23.0))
	for look: ShaderMaterial in _flames:
		look.set_shader_parameter(&"strength", _blaze)
