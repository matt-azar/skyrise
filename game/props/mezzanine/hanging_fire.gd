extends Prop
## A round fire hung from the ceiling, lit by a brass key. The flames only move
## while it burns.

const HEARTH := Vector3(0, 0.62, 0)

var burning := false

var _flames: Array[MeshInstance3D] = []
var _glow: OmniLight3D
var _crackle: AudioStreamPlayer3D
var _key: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var shader := ShaderMaterial.new()
	shader.shader = load("res://game/props/mezzanine/flame.gdshader")
	for i: int in 4:
		var sheet := QuadMesh.new()
		sheet.size = Vector2(0.5, 0.52)
		sheet.material = shader
		var flame := part(sheet, HEARTH + Vector3(0, 0.25, 0))
		flame.rotation.y = i * PI / 4.0
		flame.set_instance_shader_parameter(&"seed", i * 3.7)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flames.append(flame)
	_glow = lamp(HEARTH + Vector3(0, 0.35, 0), Color("ff9a48"), 1.6, 6.5)
	_crackle = loop("loop_fire", HEARTH, -8.0, 14.0)
	_key = pivot(Vector3(0, 0.5, 0.66))
	cylinder(0.008, 0.05, Vector3.ZERO, "#a9854a r0.32 m1", _key).rotation.x = PI / 2.0
	rounded(Vector3(0.05, 0.022, 0.008), 0.003, Vector3(0, 0, 0.026), "#a9854a r0.32 m1", _key)
	_handle = handle("", Vector3(1.3, 0.34, 1.3), Vector3(0, 0.56, 0), func(_player: Player) -> void: _light(not burning))
	_light(false, true)


func capture() -> Variant:
	return burning


func restore(state: Variant) -> void:
	_light(bool(state), true)


func _light(now: bool, instant := false) -> void:
	burning = now
	_handle.prompt = "Put out the fire" if now else "Light the fire"
	_key.rotation.z = PI / 2.0 if now else 0.0
	_glow.visible = now
	set_process(now)
	for flame: MeshInstance3D in _flames:
		flame.visible = now
		if now and not instant:
			flame.scale.y = 0.05
			create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(flame, "scale:y", 1.0, 0.9)
	if now:
		FloorManager.when_complete(_crackle.play)
	else:
		_crackle.stop()
	if not instant:
		sound("mezzanine/ignite" if now else "switch", HEARTH, -4.0)


func _process(_delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	_glow.light_energy = 1.6 + 0.22 * sin(time * 9.1) + 0.16 * sin(time * 15.7) + 0.12 * sin(time * 27.0)
