class_name LibReaderZoom
extends Control
## A picture from a book, alone and large, to go closer and move about in.

signal wants_other(way: int)

const CLOSER := 1.25
const MOST := 5.0 ## Dots of the screen for one of the picture's.
const PACE := 900.0

var picture: Texture2D
var words := ""

var _grow := 1.0
var _at := Vector2.ZERO ## The picture's top left.
var _goal := 1.0
var _around := Vector2.ZERO
var _dragging := false
var _tilted := false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	hide()


func _ready() -> void:
	set_process(false) # Here, because Godot turns it on just before.


## Shows a picture. `on` is where the player pointed, from 0 to 1 across the picture.
func look(new_picture: Texture2D, caption: String, on := Vector2(0.5, 0.5), closer := 1.7) -> void:
	picture = new_picture
	words = caption.replace("_", "").replace("\n", " ")
	_grow = fit() * closer
	_goal = _grow
	_at = size / 2.0 - picture.get_size() * on * _grow
	_dragging = false
	_hold()
	show()
	set_process(true)


func leave() -> void:
	picture = null
	hide()
	set_process(false)


## The size at which all of it is just in sight.
func fit() -> float:
	var room := size - Vector2(40, 100)
	return minf(room.x / picture.get_width(), room.y / picture.get_height())


func is_whole() -> bool:
	return _goal <= fit() * 1.02


func handle(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if _dragging:
			_at += (event as InputEventMouseMotion).relative
			_hold()
	elif event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		match click.button_index:
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE:
				_dragging = click.pressed
			MOUSE_BUTTON_WHEEL_UP:
				if click.pressed:
					go_closer(CLOSER, click.position)
			MOUSE_BUTTON_WHEEL_DOWN:
				if click.pressed:
					go_closer(1.0 / CLOSER, click.position)
	elif event is InputEventJoypadButton and event.is_pressed():
		match (event as InputEventJoypadButton).button_index:
			JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_A:
				go_closer(CLOSER * CLOSER, size / 2.0)
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_X, JOY_BUTTON_Y:
				go_closer(1.0 / CLOSER / CLOSER, size / 2.0)
			JOY_BUTTON_DPAD_LEFT:
				wants_other.emit(-1)
			JOY_BUTTON_DPAD_RIGHT:
				wants_other.emit(1)
	elif is_whole() and event is InputEventKey and event.is_action_pressed(&"left"):
		wants_other.emit(-1)
	elif is_whole() and event is InputEventKey and event.is_action_pressed(&"right"):
		wants_other.emit(1)
	elif event.is_action_pressed(&"fire", true):
		go_closer(CLOSER, size / 2.0)
	elif event.is_action_pressed(&"use_held", true):
		go_closer(1.0 / CLOSER, size / 2.0)


func go_closer(by: float, around: Vector2) -> void:
	_goal = clampf(_goal * by, fit(), maxf(MOST, fit() * 1.5))
	_around = around


func _process(delta: float) -> void:
	var was := _grow
	_grow = lerpf(_grow, _goal, 1.0 - exp(-14.0 * delta)) if absf(_goal - _grow) > _goal * 0.001 else _goal
	if _grow != was:
		_at = _around - (_around - _at) * _grow / was
	var way := Input.get_vector(&"left", &"right", &"forward", &"back")
	if way != Vector2.ZERO and not is_whole():
		_at -= way * PACE * delta * size.y / 1080.0
	if _grow != was or way != Vector2.ZERO:
		_hold()


## Keeps the picture on the screen, and in its middle where it is smaller.
func _hold() -> void:
	var wide := picture.get_size() * _grow
	for axis: int in 2:
		var spare := size[axis] - wide[axis]
		_at[axis] = spare / 2.0 if spare > 0.0 else clampf(_at[axis], spare - 60.0, 60.0)
	queue_redraw()


func _draw() -> void:
	if picture == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.024, 0.02, 0.97))
	draw_texture_rect(picture, Rect2(_at, picture.get_size() * _grow), false)
	if words.is_empty():
		return
	var line := TextLine.new()
	line.add_string(words, LibType.font("serif_italic"), 24)
	line.width = size.x * 0.8
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var wide := minf(line.get_line_width(), size.x * 0.8)
	draw_rect(Rect2((size.x - wide) / 2.0 - 18.0, size.y - 78.0, wide + 36.0, 40.0), Color(0, 0, 0, 0.62))
	line.draw(get_canvas_item(), Vector2((size.x - wide) / 2.0, size.y - 74.0), Color("e8dcc0"))
