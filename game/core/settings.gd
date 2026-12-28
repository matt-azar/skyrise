extends Node
## Player preferences and the input map. Kept apart from the save.

signal graphics_changed

const FILE := "settings.cfg"
const SKIES: Array[String] = ["res://art/blue_hour.tres", "res://art/underground.tres"]
## What each choice of graphics draws. The first is the look the game is made for.
## `scale` is how much of the screen's sharpness the 3D view has. Words on the screen
## stay sharp. `lamps_from` is for LampLight, `finale_detail` for the shaders of the finale. `soft_glow`
## enlarges the glow around lamps smoothly, which costs a small card 3.5 ms. `plainness` is how far off a
## shape may be, in dots of the screen, before a finer one is drawn. A coarser picture hides more of it.
## In the lobby at 1080p, Intel UHD 630 draws 17, 34 and 58 frames a second.
const GRAPHICS: Array[Dictionary] = [
	{"name": "High", "scale": 1.0, "msaa": Viewport.MSAA_2X, "corner_shade": true, "lamps_from": 0.0, "finale_detail": 1.0, "soft_glow": true, "plainness": 1.0},
	{"name": "Medium", "scale": 0.77, "msaa": Viewport.MSAA_2X, "corner_shade": false, "lamps_from": 6.5, "finale_detail": 0.5, "soft_glow": true, "plainness": 1.5},
	{"name": "Low", "scale": 0.5, "msaa": Viewport.MSAA_2X, "corner_shade": false, "lamps_from": 12.0, "finale_detail": 0.0, "soft_glow": false, "plainness": 3.0},
]

var mouse_sensitivity := 1.0
var field_of_view := 75.0
var head_bob := true
var volume := 0.8
var fullscreen := false
var graphics := 0 ## Which of GRAPHICS.

var _skies := SKIES.map(func(path: String) -> Resource: return load(path)) # Held, or the game would read them afresh.


func _ready() -> void:
	_bind_actions()
	var config := ConfigFile.new()
	if config.load(_path()) == OK:
		mouse_sensitivity = config.get_value("input", "mouse_sensitivity", mouse_sensitivity)
		field_of_view = config.get_value("video", "field_of_view", field_of_view)
		head_bob = config.get_value("video", "head_bob", head_bob)
		volume = config.get_value("sound", "volume", volume)
		fullscreen = config.get_value("video", "fullscreen", fullscreen)
		graphics = clampi(config.get_value("video", "graphics", graphics), 0, GRAPHICS.size() - 1)
	apply()


func set_volume(new_volume: float) -> void:
	volume = new_volume
	AudioServer.set_bus_volume_linear(0, volume)


func set_graphics(choice: int) -> void:
	graphics = choice
	_apply_graphics()
	graphics_changed.emit()


func apply() -> void:
	AudioServer.set_bus_mute(0, Args.has("shots") or Args.has("bench") or Args.has("parts"))
	set_volume(volume)
	_apply_graphics()
	if DisplayServer.get_name() == "headless" or Args.has("shots") or Args.has("bench") or Args.has("parts"):
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen \
			else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)


## The one of GRAPHICS in use.
func in_use() -> Dictionary:
	for option: Dictionary in GRAPHICS: # scripts/bench --graphics=low
		if String(option.name).to_lower() == Args.value("graphics"):
			return option
	return GRAPHICS[graphics]


func _apply_graphics() -> void:
	var chosen := in_use()
	var screen := get_tree().root
	screen.scaling_3d_scale = chosen.scale
	screen.msaa_3d = chosen.msaa
	screen.mesh_lod_threshold = chosen.plainness
	get_tree().set_group(SecondView.MIRRORS, &"scaling_3d_scale", chosen.scale)
	get_tree().set_group(SecondView.MIRRORS, &"mesh_lod_threshold", chosen.plainness)
	RenderingServer.environment_glow_set_use_bicubic_upscale(chosen.soft_glow)
	RenderingServer.global_shader_parameter_set(&"finale_detail", chosen.finale_detail)
	for sky: Environment in _skies:
		sky.ssao_enabled = chosen.corner_shade


func store() -> void:
	var config := ConfigFile.new()
	config.set_value("input", "mouse_sensitivity", mouse_sensitivity)
	config.set_value("video", "field_of_view", field_of_view)
	config.set_value("video", "head_bob", head_bob)
	config.set_value("video", "fullscreen", fullscreen)
	config.set_value("video", "graphics", graphics)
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
	_action("rise", [_key(KEY_SPACE), _button(JOY_BUTTON_RIGHT_SHOULDER)])
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	_action("hop", [_key(KEY_SPACE), _button(JOY_BUTTON_LEFT_SHOULDER)]) # Only where Player.hop allows it.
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
