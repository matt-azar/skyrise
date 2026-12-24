class_name GymGauge
extends CanvasLayer
## The bar at the bottom of the screen for lifting: where the weight is, and the
## place to let go.

const PAPER := Color("f1ece0")
const YELLOW := Color("f2b632")
const ORANGE := Color("e4572e")
const DARK := Color(0.11, 0.17, 0.29, 0.82)
const WIDE := 420.0
const TALL := 20.0

var value := 0.0
## Where letting go counts, from 0 to `most`.
var zone := Vector2(0.95, 1.05)
var most := 1.3
var label := ""
var tally := ""

var _face: Control
var _font := Lettering.font("bold")
var _word: Label
var _tween: Tween


func _init() -> void:
	layer = 1
	_face = Control.new()
	_face.set_anchors_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.draw.connect(_paint)
	add_child(_face)
	_word = Label.new()
	_word.anchor_right = 1.0
	_word.anchor_top = 0.24
	_word.anchor_bottom = 0.24
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Lettering.apply(_word, "round", 64, YELLOW)
	_word.add_theme_color_override("font_outline_color", Color("1c2b4a"))
	_word.add_theme_constant_override("outline_size", 14)
	_word.modulate.a = 0.0
	add_child(_word)


func update(new_value: float, new_zone: Vector2, new_label: String, new_tally: String) -> void:
	if new_value == value and new_zone == zone and new_label == label and new_tally == tally:
		return
	value = new_value
	zone = new_zone
	label = new_label
	tally = new_tally
	_face.queue_redraw()


func cheer(text: String) -> void:
	_word.text = text
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_word, ^"modulate:a", 1.0, 0.1)
	_tween.tween_interval(0.7)
	_tween.tween_property(_word, ^"modulate:a", 0.0, 0.4)


func _paint() -> void:
	var from := Vector2(_face.size.x / 2.0 - WIDE / 2.0, _face.size.y - 168.0)
	_pill(Rect2(from - Vector2(8, 8), Vector2(WIDE + 16, TALL + 16)), DARK)
	_pill(Rect2(from, Vector2(WIDE, TALL)), Color(PAPER, 0.16))
	var good := value >= zone.x and value <= zone.y
	if value > 0.01:
		_pill(Rect2(from, Vector2(maxf(WIDE * minf(value / most, 1.0), TALL), TALL)), YELLOW if good else (PAPER if value < zone.x else ORANGE))
	_face.draw_rect(Rect2(from.x + WIDE * zone.x / most, from.y - 5, WIDE * (zone.y - zone.x) / most, TALL + 10), YELLOW, false, 3.0)
	_write(from + Vector2(0, -18), label, HORIZONTAL_ALIGNMENT_LEFT)
	_write(from + Vector2(0, -18), tally, HORIZONTAL_ALIGNMENT_RIGHT)


func _write(at: Vector2, text: String, side: HorizontalAlignment) -> void:
	_face.draw_string_outline(_font, at, text, side, WIDE, 22, 8, DARK)
	_face.draw_string(_font, at, text, side, WIDE, 22, PAPER)


func _pill(rect: Rect2, color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(int(rect.size.y / 2.0))
	_face.draw_style_box(style, rect)
