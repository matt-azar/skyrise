class_name HauntedSleepShade
extends CanvasLayer
## Lowers the light over the whole view for a while. Baked light can't go down,
## so this does. 1 is black.

var _sheet: ShaderMaterial
var _tween: Tween
var _amount := 0.0


static func over(parent: Node, tint := Color.BLACK) -> HauntedSleepShade:
	var shade := HauntedSleepShade.new()
	shade.layer = 0 # Under the captions.
	shade._sheet = ShaderMaterial.new()
	shade._sheet.shader = load("res://game/props/haunted/sleep/shade.gdshader") as Shader
	shade._sheet.set_shader_parameter(&"tint", tint)
	var cover := ColorRect.new()
	cover.material = shade._sheet
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(cover)
	shade.hide()
	parent.add_child(shade)
	return shade


func to(goal: float, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_amount, _amount, goal, maxf(seconds, 0.01)).set_trans(Tween.TRANS_SINE)


func amount() -> float:
	return _amount


func _set_amount(now: float) -> void:
	_amount = now
	visible = now > 0.003
	_sheet.set_shader_parameter(&"amount", now)
