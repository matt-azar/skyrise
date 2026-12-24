class_name PenthouseEyepiece
extends CanvasLayer
## The round view through the telescope, and the small engraved figures beside it.

const SHADER := preload("res://game/props/penthouse/model_eyepiece.gdshader")

var blur := 0.0
## Whether the eye is at the lens. The view opens and shuts by itself.
var open := true
var left: Label
var right: Label

var _glass: ColorRect
var _paint: ShaderMaterial
var _age := 0.0
var _opening := 0.0
var _shade := 0.0


func _init() -> void:
	layer = 0 # Under the subtitles and hints.
	_paint = ShaderMaterial.new()
	_paint.shader = SHADER
	_glass = ColorRect.new()
	_glass.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass.material = _paint
	add_child(_glass)
	left = _label(0.02, 0.2, HORIZONTAL_ALIGNMENT_LEFT)
	right = _label(0.8, 0.98, HORIZONTAL_ALIGNMENT_RIGHT)
	_draw_state()


func _process(delta: float) -> void:
	_age += delta
	_shade = move_toward(_shade, 1.0 if open else 0.0, delta / (0.3 if open else 0.25))
	if open and _age > 0.45:
		_opening = move_toward(_opening, 1.0, delta / 0.5)
	_draw_state()
	if not open and _shade <= 0.0:
		queue_free()


func _draw_state() -> void:
	var size := _glass.get_viewport_rect().size if is_inside_tree() else Vector2(16, 9)
	_paint.set_shader_parameter(&"aspect", size.x / size.y)
	_paint.set_shader_parameter(&"blur", blur)
	_paint.set_shader_parameter(&"opening", smoothstep(0.0, 1.0, _opening))
	_paint.set_shader_parameter(&"shade", _shade)
	left.modulate.a = _opening * _shade
	right.modulate.a = _opening * _shade


func _label(from: float, to: float, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.anchor_left = from
	label.anchor_right = to
	label.anchor_top = 0.4
	label.anchor_bottom = 0.6
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Lettering.apply(label, "serif", 26, Color("b8935a"))
	add_child(label)
	return label
