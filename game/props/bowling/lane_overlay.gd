class_name BowlingOverlay
extends CanvasLayer
## The small gauge for the swing, and one word for a good ball.

const CREAM := Color("efe2c6")
const TEAL := Color("1d6b6e")
const TANGERINE := Color("e07a38")
const DARK := Color(0.09, 0.08, 0.075, 0.78)

var _gauge: Control
var _font := Lettering.font("sign") # Kept, or its words would vanish.
var _word: Label
var _swing := 0.0
var _swinging := false
var _spin := 0
var _pounds := 12


func _init() -> void:
	layer = 1
	_gauge = Control.new()
	_gauge.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gauge.draw.connect(_paint)
	add_child(_gauge)
	_word = Label.new()
	_word.anchor_right = 1.0
	_word.anchor_top = 0.2
	_word.anchor_bottom = 0.2
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Lettering.apply(_word, "script", 92, CREAM)
	_word.add_theme_color_override("font_outline_color", Color("8a3512"))
	_word.add_theme_constant_override("outline_size", 14)
	_word.modulate.a = 0.0
	add_child(_word)


func show_gauge(on: bool) -> void:
	_gauge.visible = on


func set_state(swing: float, swinging: bool, spin: int, pounds: int) -> void:
	if swing == _swing and swinging == _swinging and spin == _spin and pounds == _pounds:
		return
	_swing = swing
	_swinging = swinging
	_spin = spin
	_pounds = pounds
	_gauge.queue_redraw()


func cheer(text: String) -> void:
	_word.text = text
	var tween := create_tween()
	tween.tween_property(_word, ^"modulate:a", 1.0, 0.15)
	tween.tween_interval(1.3)
	tween.tween_property(_word, ^"modulate:a", 0.0, 0.5)


func _paint() -> void:
	var wide := 420.0
	var tall := 22.0
	var from := Vector2(_gauge.size.x / 2.0 - wide / 2.0, _gauge.size.y - 178.0)
	_pill(Rect2(from - Vector2(8, 8), Vector2(wide + 16, tall + 16)), DARK)
	var most := BowlingLane.SWING_END
	var sweet := BowlingLane.SWEET
	_pill(Rect2(from, Vector2(wide, tall)), Color(CREAM, 0.16))
	if _swing > 0.0:
		var far := wide * minf(_swing / most, 1.0)
		var good := absf(_swing - sweet) < BowlingLane.SWEET_WIDE
		_pill(Rect2(from, Vector2(maxf(far, tall), tall)), CREAM if good else (TEAL.lightened(0.25) if _swing < sweet else TANGERINE))
	# The place to let go.
	var middle := from.x + wide * sweet / most
	var half := wide * BowlingLane.SWEET_WIDE / most
	_gauge.draw_rect(Rect2(middle - half, from.y - 5, half * 2.0, tall + 10), TANGERINE, false, 3.0)
	_gauge.draw_string_outline(_font, from + Vector2(0, -18), "%d LB" % _pounds, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 8, DARK)
	_gauge.draw_string(_font, from + Vector2(0, -18), "%d LB" % _pounds, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, CREAM)
	if _swinging:
		_text_at(Vector2(middle, from.y - 18), "LET GO")
	# Spin: dots to the side the ball will curve.
	var center := Vector2(from.x + 160, from.y - 26)
	for i: int in range(-BowlingLane.SPINS, BowlingLane.SPINS + 1):
		var at := center + Vector2(i * 24, 0)
		var lit := i == 0 and _spin == 0 or i != 0 and signi(i) == signi(_spin) and absi(i) <= absi(_spin)
		_gauge.draw_circle(at, 9.0, DARK, true, -1.0, true)
		_gauge.draw_circle(at, 6.0 if i != 0 else 4.0, TANGERINE if lit else Color(CREAM, 0.35), true, -1.0, true)


func _text_at(at: Vector2, text: String) -> void:
	var wide := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	_gauge.draw_string_outline(_font, at - Vector2(wide / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 8, DARK)
	_gauge.draw_string(_font, at - Vector2(wide / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, CREAM)


func _pill(rect: Rect2, color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(int(rect.size.y / 2.0))
	_gauge.draw_style_box(style, rect)
