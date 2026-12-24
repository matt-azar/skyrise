class_name HotelBarGlow
extends CanvasLayer
## A drink's short, pleasant effect: the picture warms and sways a little.

const FADE := 0.035 # How much wears off each second.

static var _shown: HotelBarGlow

var amount := 0.0

var _shade: ShaderMaterial
var _seen := 0.0


static func warm(from: Node, more: float) -> void:
	if not is_instance_valid(_shown) or not _shown.is_inside_tree():
		_shown = HotelBarGlow.new()
		from.get_tree().root.add_child(_shown)
	_shown.amount = minf(_shown.amount + more, 1.0)


func _init() -> void:
	name = "BarGlow"
	layer = 0 # Under all words.
	var sheet := ColorRect.new()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade = ShaderMaterial.new()
	_shade.shader = load("res://game/props/hotel/bar_glow.gdshader")
	sheet.material = _shade
	add_child(sheet)


func _process(delta: float) -> void:
	amount -= FADE * delta
	_seen = lerpf(_seen, maxf(amount, 0.0), 1.0 - exp(-1.5 * delta))
	_shade.set_shader_parameter(&"amount", _seen)
	if amount <= 0.0 and _seen < 0.01:
		queue_free()
