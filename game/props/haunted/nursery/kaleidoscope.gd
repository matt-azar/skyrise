class_name HauntedKaleidoscope
extends HauntedNursery
## A brass kaleidoscope on a stand. Turn it with A and D. Turn it far enough and
## what is inside turns round to look at you.


var turned := 0.0

var _tube: Node3D
var _station: PropStation
var _look: ShaderMaterial
var _blink := 0.0


func _ready() -> void:
	lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.062, 0.008), Vector2(0.02, 0.02), Vector2(0.01, 0.04), Vector2(0.008, 0.12), Vector2(0.014, 0.13), Vector2(0, 0.14)], Vector3.ZERO, "haunted_brass")
	_tube = pivot(Vector3(0, 0.15, 0))
	_tube.rotation.x = 0.3
	var barrel := part(HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.02, 0.008), Vector2(0.022, 0.016), Vector2(0.026, 0.02), Vector2(0.026, 0.2), Vector2(0.031, 0.203), Vector2(0.031, 0.235), Vector2(0.027, 0.24), Vector2(0, 0.236)]), Blocks.material("#54283c r0.35"), 24), Vector3(0, 0, 0.11), _tube)
	barrel.rotation.x = -PI / 2.0
	for z: float in [0.088, -0.08, -0.1]:
		part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.026, -0.004), Vector2(0.0285, -0.003), Vector2(0.0285, 0.003), Vector2(0.026, 0.004)]), Blocks.material("haunted_brass"), 24), Vector3(0, 0, z), _tube).rotation.x = PI / 2.0
	_station = station("Look into the kaleidoscope", "A and D: turn it", Vector3(0.16, 0.24, 0.3), Vector3(0, 0.14, 0), Vector3(0, 0.19, 0.17), Vector3(0, 0.12, -0.2))
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/haunted/nursery/kaleidoscope.gdshader") as Shader
	_look.set_shader_parameter(&"eye", load(PICTURES + "eye_green.png"))
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var sheet := ColorRect.new()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.material = _look
	layer.add_child(sheet)
	layer.hide()
	_station.began.connect(func() -> void:
		set_process(true)
		if await pause(0.45) and _station.in_use():
			layer.show())
	_station.finished.connect(func() -> void:
		layer.hide()
		set_process(false))
	set_process(false)


func _process(delta: float) -> void:
	var push := _station.stick().x
	if push != 0.0:
		if roundi(turned * 5.0) != roundi((turned + push * delta * 0.5) * 5.0):
			sound(N + "clink", Vector3(0, 0.15, 0), -24.0, randf_range(1.6, 2.2))
		turned += push * delta * 0.5
		_tube.rotation.z = turned
	var wanted := 1.0 if absf(turned) > 2.2 and push == 0.0 and fmod(absf(turned), 2.2) < 0.9 else 0.0
	_blink = move_toward(_blink, wanted, delta * (0.5 if wanted > 0.0 else 3.0))
	_look.set_shader_parameter(&"turn", turned)
	_look.set_shader_parameter(&"open", _blink)
	_look.set_shader_parameter(&"shape", get_viewport().get_visible_rect().size.aspect())
