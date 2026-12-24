class_name GymShotMeter
extends CanvasLayer
## The arc round the crosshair while a shot is held: let go as it meets the mark.

const RADIUS := 36.0
const FROM := -PI * 0.86 ## Radians, from the right and clockwise.
const SWEEP := PI * 0.72
const LINGER := 0.9

var _dial: Dial


func _init() -> void:
	name = "ShotMeter"
	_dial = Dial.new()
	_dial.set_anchors_preset(Control.PRESET_CENTER)
	add_child(_dial)
	_dial.hide()
	set_process(false)


## How long the shot has been held, in seconds.
func hold(seconds: float) -> void:
	_dial.held = seconds
	_dial.left = -1.0
	_dial.word = ""
	_dial.modulate.a = 1.0
	_dial.show()
	_dial.queue_redraw()
	set_process(false)


## Shows for a moment where the shot was let go.
func let_go(seconds: float, word: String) -> void:
	hold(seconds)
	_dial.word = word
	_dial.left = LINGER
	set_process(true)


func clear() -> void:
	_dial.hide()
	set_process(false)


func _process(delta: float) -> void:
	_dial.left -= delta
	_dial.modulate.a = clampf(_dial.left / 0.35, 0.0, 1.0)
	if _dial.left <= 0.0:
		clear()


class Dial extends Control:
	var held := 0.0
	var left := -1.0
	var word := ""

	func _draw() -> void:
		var angle := func(seconds: float) -> float: return FROM + SWEEP * clampf(seconds / GymHeldBall.FULL, 0.0, 1.0)
		draw_arc(Vector2.ZERO, RADIUS, FROM, FROM + SWEEP, 40, Color(0, 0, 0, 0.35), 7.0, true)
		draw_arc(Vector2.ZERO, RADIUS, FROM, FROM + SWEEP, 40, Color(1, 1, 1, 0.3), 4.0, true)
		var good := absf(held - GymHeldBall.SET) < GymHeldBall.WINDOW
		var color := Color("f2b632") if good else Color("e4572e")
		if held > 0.01:
			draw_arc(Vector2.ZERO, RADIUS, FROM, angle.call(held), 40, color, 4.0, true)
		for side: float in [-1.0, 1.0]: # The mark is as wide as the good moment.
			var way := Vector2.from_angle(angle.call(GymHeldBall.SET + side * GymHeldBall.WINDOW))
			draw_line(way * (RADIUS - 7.0), way * (RADIUS + 8.0), Color.WHITE, 2.0, true)
		if not word.is_empty():
			var font := ThemeDB.fallback_font
			var wide := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
			draw_string_outline(font, Vector2(-wide / 2.0, -RADIUS - 16.0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0, 0, 0, 0.7))
			draw_string(font, Vector2(-wide / 2.0, -RADIUS - 16.0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
