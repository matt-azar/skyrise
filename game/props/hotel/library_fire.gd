extends Prop
## The fireplace. Another log makes it blaze for a minute. The mantel clock
## keeps real time. The room is at +Z.

const FULL := 1.35
const LOW := 0.72

var _blaze := LOW
var _light: OmniLight3D
var _flames: Array[ShaderMaterial] = []
var _crackle: AudioStreamPlayer3D
var _logs := 0
var _hands: Array[Node3D] = []
var _tick := 0.0
var _far := false


func _ready() -> void:
	for i: int in 3:
		var sheet := QuadMesh.new()
		sheet.size = Vector2(0.62 - i * 0.1, 0.55)
		var look := ShaderMaterial.new()
		look.shader = load("res://game/props/hotel/library_flame.gdshader") as Shader
		look.set_shader_parameter(&"seed", i * 7.3)
		sheet.material = look
		var flame := part(sheet, Vector3((i - 1) * 0.09, 0.375, -0.02 + i * 0.045))
		flame.rotation.y = (i - 1) * 0.35
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flames.append(look)
	_light = lamp(Vector3(0, 0.55, 0.65), Color("ff9a48"), 1.0, 4.0)
	_crackle = loop("loop_hotel_lib_fire", Vector3(0, 0.4, 0.1), -10.0, 12.0)
	_crackle.play()
	handle("Put a log on the fire", Vector3(1.0, 0.75, 0.2), Vector3(0, 0.45, 0.42), func(_player: Player) -> void: _feed())
	for i: int in 2:
		var hand := pivot(Vector3(0, 1.487, 0.262))
		box(Vector3(0.005 - i * 0.002, 0.04 + i * 0.016, 0.0015), Vector3(0, 0.018 + i * 0.008, 0), "#141210", hand)
		_hands.append(hand)
	_show()


func _feed() -> void:
	_logs += 1
	sound("hotel_lib_log", Vector3(0, 0.3, 0.1), -3.0)
	create_tween().tween_property(self, "_blaze", FULL, 1.6).set_trans(Tween.TRANS_SINE)
	if _logs == 3:
		Captions.say(self, "The log pile never seems to get any lower.")


func _process(delta: float) -> void:
	_tick -= delta
	if _tick <= 0.0:
		_tick = 1.0
		var player := get_tree().get_first_node_in_group(&"player") as Node3D
		_far = player == null or absf(player.global_position.y - global_position.y) > 3.0 or player.global_position.distance_to(global_position) > 15.0
		var now := Time.get_time_dict_from_system()
		_hands[0].rotation.z = -TAU * (fmod(now.hour, 12.0) + now.minute / 60.0) / 12.0
		_hands[1].rotation.z = -TAU * now.minute / 60.0
	if _far:
		return
	_blaze = move_toward(_blaze, LOW, delta * 0.009)
	_show()


func _show() -> void:
	var time := Time.get_ticks_msec() / 1000.0
	_light.light_energy = _blaze * (1.3 + 0.16 * sin(time * 9.0) + 0.12 * sin(time * 14.3 + 1.0) + 0.1 * sin(time * 23.0))
	for look: ShaderMaterial in _flames:
		look.set_shader_parameter(&"strength", _blaze)
