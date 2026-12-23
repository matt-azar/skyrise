extends Node
## Player preferences and the input map. Kept apart from the save.

const FILE := "settings.cfg"

var mouse_sensitivity := 1.0
var field_of_view := 75.0
var head_bob := true
var volume := 0.8
var fullscreen := false


func _ready() -> void:
	_bind_actions()
	var config := ConfigFile.new()
	if config.load(_path()) == OK:
		mouse_sensitivity = config.get_value("input", "mouse_sensitivity", mouse_sensitivity)
		field_of_view = config.get_value("video", "field_of_view", field_of_view)
		head_bob = config.get_value("video", "head_bob", head_bob)
		volume = config.get_value("sound", "volume", volume)
		fullscreen = config.get_value("video", "fullscreen", fullscreen)
	apply()


func set_volume(new_volume: float) -> void:
	volume = new_volume
	AudioServer.set_bus_volume_linear(0, volume)


func apply() -> void:
	AudioServer.set_bus_mute(0, Args.has("shots") or Args.has("bench"))
	set_volume(volume)
	if DisplayServer.get_name() == "headless" or Args.has("shots") or Args.has("bench"):
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen \
			else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


func store() -> void:
	var config := ConfigFile.new()
	config.set_value("input", "mouse_sensitivity", mouse_sensitivity)
	config.set_value("video", "field_of_view", field_of_view)
	config.set_value("video", "head_bob", head_bob)
	config.set_value("video", "fullscreen", fullscreen)
	config.set_value("sound", "volume", volume)
	config.save(_path())


func _path() -> String:
	return Args.value("save-dir", "user://").path_join(FILE)


func _bind_actions() -> void:
	_action("forward", [_key(KEY_W), _key(KEY_UP), _axis(JOY_AXIS_LEFT_Y, -1)])
	_action("back", [_key(KEY_S), _key(KEY_DOWN), _axis(JOY_AXIS_LEFT_Y, 1)])
	_action("left", [_key(KEY_A), _key(KEY_LEFT), _axis(JOY_AXIS_LEFT_X, -1)])
	_action("right", [_key(KEY_D), _key(KEY_RIGHT), _axis(JOY_AXIS_LEFT_X, 1)])
	_action("look_up", [_axis(JOY_AXIS_RIGHT_Y, -1)])
	_action("look_down", [_axis(JOY_AXIS_RIGHT_Y, 1)])
	_action("look_left", [_axis(JOY_AXIS_RIGHT_X, -1)])
	_action("look_right", [_axis(JOY_AXIS_RIGHT_X, 1)])
	_action("sprint", [_key(KEY_SHIFT), _button(JOY_BUTTON_LEFT_STICK)])
	_action("crouch", [_key(KEY_CTRL), _key(KEY_C), _button(JOY_BUTTON_RIGHT_STICK)])
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	_action("interact", [_key(KEY_E), click, _button(JOY_BUTTON_A)])
	# Buttons on an arcade machine. Walking keys are its stick.
	_action("fire", [_key(KEY_SPACE), _key(KEY_ENTER), _key(KEY_E), _button(JOY_BUTTON_A)])
	_action("extra", [_key(KEY_Q), _button(JOY_BUTTON_X)])
	_action("leave", [_key(KEY_ESCAPE), _button(JOY_BUTTON_B)])
	_action("pause", [_key(KEY_ESCAPE), _button(JOY_BUTTON_START)])


func _action(id: StringName, events: Array[InputEvent]) -> void:
	InputMap.add_action(id, 0.2)
	for event: InputEvent in events:
		InputMap.action_add_event(id, event)


func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	return event


func _button(index: JoyButton) -> InputEventJoypadButton:
	var event := InputEventJoypadButton.new()
	event.button_index = index
	return event


func _axis(axis: JoyAxis, direction: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = direction
	return event
