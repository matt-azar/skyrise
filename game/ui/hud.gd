class_name Hud
extends CanvasLayer
## Crosshair, prompts, floor titles and the pause menu.

signal quit_requested

@onready var _dot: Control = %Dot
@onready var _prompt: Label = %Prompt
@onready var _hint: Label = %Hint
@onready var _title: Label = %Title
@onready var _pause: Control = %Pause
@onready var _resume: Button = %Resume
@onready var _sensitivity: HSlider = %Sensitivity
@onready var _view: HSlider = %View
@onready var _volume: HSlider = %Volume
@onready var _bob: CheckButton = %Bob
@onready var _fullscreen: CheckButton = %Fullscreen
@onready var _graphics: OptionButton = %Graphics

var _title_tween: Tween
var _hint_tween: Tween


func _ready() -> void:
	_prompt.text = ""
	_hint.modulate.a = 0.0
	_title.modulate.a = 0.0
	_pause.hide()
	_resume.pressed.connect(close_pause)
	(%Quit as Button).pressed.connect(func() -> void: quit_requested.emit())
	_sensitivity.value = Settings.mouse_sensitivity
	_view.value = Settings.field_of_view
	_volume.value = Settings.volume
	_volume.value_changed.connect(Settings.set_volume) # Heard at once.
	_bob.button_pressed = Settings.head_bob
	_fullscreen.button_pressed = Settings.fullscreen
	for option: Dictionary in Settings.GRAPHICS:
		_graphics.add_item(option.name)
	_graphics.select(Settings.graphics)
	_graphics.item_selected.connect(Settings.set_graphics) # Seen at once.


func show_prompt(text: String) -> void:
	_prompt.text = "" if text.is_empty() else "[E]  " + text
	_dot.modulate.a = 0.35 if text.is_empty() else 1.0


## Says once, along the bottom, what the player can do where they are.
func show_hint(text: String) -> void:
	if _hint_tween != null:
		_hint_tween.kill()
	_hint_tween = create_tween()
	if not text.is_empty():
		_hint.text = text
		_hint_tween.tween_property(_hint, "modulate:a", 1.0, 0.4)
		_hint_tween.tween_interval(5.0)
	_hint_tween.tween_property(_hint, "modulate:a", 0.0, 0.6)


## Hides the crosshair while the player uses a station.
func set_using(using: bool) -> void:
	_dot.visible = not using


func show_title(label: String, floor_name: String) -> void:
	_title.text = "%s   %s" % [label, floor_name]
	if _title_tween != null:
		_title_tween.kill()
	_title_tween = create_tween()
	_title_tween.tween_property(_title, "modulate:a", 1.0, 0.6)
	_title_tween.tween_interval(2.5)
	_title_tween.tween_property(_title, "modulate:a", 0.0, 1.2)


func open_pause() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_pause.show()
	_resume.grab_focus()


func close_pause() -> void:
	Settings.mouse_sensitivity = _sensitivity.value
	Settings.field_of_view = _view.value
	Settings.head_bob = _bob.button_pressed
	Settings.fullscreen = _fullscreen.button_pressed
	Settings.apply()
	Settings.store()
	_pause.hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _input(event: InputEvent) -> void:
	if _pause.visible and event.is_action_pressed(&"pause"):
		close_pause()
		get_viewport().set_input_as_handled()
