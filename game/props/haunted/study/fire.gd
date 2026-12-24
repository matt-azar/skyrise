class_name HauntedStudyFire
extends HauntedProp
## The library's coal fire. It takes a shovel of coal, and a deed.

const FULL := 1.4
const LOW := 0.75

var _blaze := LOW
var _light: OmniLight3D
var _flames: Array[ShaderMaterial] = []
var _sheets: Array[MeshInstance3D] = []
var _feeder: Interactable
var _green := 0.0


func _ready() -> void:
	for i: int in 3:
		var sheet := QuadMesh.new()
		sheet.size = Vector2(0.6 - i * 0.1, 0.5)
		var look := ShaderMaterial.new()
		look.shader = load("res://game/props/hotel/hearth_flame.gdshader") as Shader
		look.set_shader_parameter(&"seed", i * 5.7 + 2.0)
		look.set_shader_parameter(&"tongues", 6.0 - i)
		sheet.material = look
		var flame := part(sheet, Vector3((i - 1) * 0.09, 0.52, -0.02 + i * 0.045))
		flame.rotation.y = (i - 1) * 0.35
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flames.append(look)
		_sheets.append(flame)
	for i: int in 22: # Coals.
		var coal := ball(0.03 + 0.014 * absf(sin(i * 5.1)), Vector3(sin(i * 2.7) * 0.24, 0.29 + 0.03 * cos(i * 3.3), 0.03 + cos(i * 1.9) * 0.08), "#ff5a18 r0.9 g1.6" if i % 3 == 0 else "#1a1412 r0.9")
		coal.scale.y = 0.8
	_light = lamp(Vector3(0, 0.6, 0.6), Color("ff9a48"), 1.0, 4.6)
	loop("loop_hotel_lib_fire", Vector3(0, 0.4, 0.1), -9.0, 11.0).play()
	_feeder = handle("Put coal on the fire", Vector3(0.8, 0.75, 0.3), Vector3(0, 0.5, 0.25), func(player: Player) -> void: _feed(player))
	_show()


func _feed(player: Player) -> void:
	if Hands.has(self, "haunted_deed"):
		Hands.of(player).discard()
		burn_deed()
		return
	sound("hotel_lib_log", Vector3(0, 0.3, 0.1), -4.0, 1.2)
	create_tween().tween_property(self, ^"_blaze", FULL, 1.4).set_trans(Tween.TRANS_SINE)


func burn_deed() -> void:
	sound("haunted_study_burn", Vector3(0, 0.4, 0.1), 0.0)
	create_tween().tween_property(self, ^"_blaze", FULL * 1.5, 0.6)
	var tint := create_tween()
	tint.tween_property(self, ^"_green", 1.0, 0.5)
	tint.tween_property(self, ^"_green", 0.0, 5.0)
	fact("haunted_study_deed_burned")
	HauntedStudy.tell(self, &"deed_burned")
	await get_tree().create_timer(3.0, false).timeout
	if is_inside_tree():
		Voice.add_to(self, Vector3(0, 2.2, 0.4)).speak("haunted_study/burned")


func _process(delta: float) -> void:
	if not HauntedStudy.is_near(self, 13.0):
		return
	_feeder.prompt = "Burn the deed" if Hands.has(self, "haunted_deed") else "Put coal on the fire"
	_blaze = move_toward(_blaze, LOW, delta * 0.012)
	_show()


func _show() -> void:
	var time := Time.get_ticks_msec() / 1000.0
	_light.light_energy = _blaze * (1.25 + 0.13 * sin(time * 9.0) + 0.1 * sin(time * 14.3 + 1.0) + 0.07 * sin(time * 23.0))
	_light.light_color = Color("ff9a48").lerp(Color("7dffb0"), _green)
	for look: ShaderMaterial in _flames:
		look.set_shader_parameter(&"strength", _blaze)
