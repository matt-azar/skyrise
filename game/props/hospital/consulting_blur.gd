class_name HospitalConsultingBlur
extends CanvasLayer
## Seeing through a lens. `power` is how wrong the lens is, in diopters.

const RADIUS := 0.0125 # Of the blur for one diopter, as a part of the picture's height.

var power := 0.0
var _look: ShaderMaterial
var _tween: Tween


func _init(eyepiece := true) -> void:
	layer = -1 # Under the game's own words.
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/hospital/consulting_blur.gdshader") as Shader
	_look.set_shader_parameter(&"eyepiece", 1.0 if eyepiece else 0.0)
	var pane := ColorRect.new()
	pane.set_anchors_preset(Control.PRESET_FULL_RECT)
	pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pane.material = _look
	add_child(pane)


## Swings another lens in.
func change(to: float, seconds := 0.16) -> void:
	power = to
	if _tween != null:
		_tween.kill()
	var from := float(_look.get_shader_parameter(&"blur")) if _look.get_shader_parameter(&"blur") != null else 0.0
	_tween = create_tween()
	_tween.tween_method(func(done: float) -> void:
		_look.set_shader_parameter(&"slip", done)
		_look.set_shader_parameter(&"blur", lerpf(from, absf(to) * RADIUS, done) + 0.012 * sin(done * PI)), 0.0, 1.0, seconds)
