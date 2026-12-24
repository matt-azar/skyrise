class_name PianoStation
extends ActivityStation
## Sitting down to play. Two rows of the computer's keyboard are two octaves,
## as in music trackers, and the mouse can play any key.

## Computer keys by their place on the board, counting up from C.
const LOWER: Array[Key] = [
	KEY_Z, KEY_S, KEY_X, KEY_D, KEY_C, KEY_V, KEY_G, KEY_B, KEY_H, KEY_N, KEY_J, KEY_M,
	KEY_COMMA, KEY_L, KEY_PERIOD, KEY_SEMICOLON, KEY_SLASH,
]
const UPPER: Array[Key] = [
	KEY_Q, KEY_2, KEY_W, KEY_3, KEY_E, KEY_R, KEY_5, KEY_T, KEY_6, KEY_Y, KEY_7, KEY_U,
	KEY_I, KEY_9, KEY_O, KEY_0, KEY_P, KEY_BRACKETLEFT, KEY_EQUAL, KEY_BRACKETRIGHT,
]

var keys: PianoKeys
var voice: PianoVoice
## The C that Z plays.
var bottom := 48

## The note each computer key started, so that it stops the same one.
var _playing: Dictionary[Key, int] = {}
var _mouse := -1


func _init() -> void:
	super()
	prompt = "Play the piano"
	wants_mouse = true
	hint = "[Z] to [/] and [Q] to [P]  Play      [Left] [Right]  Octave      [Space]  Pedal"


func _begin() -> void:
	voice.warm_up()


func _finish() -> void:
	for note: int in _playing.values():
		keys.release(note)
	_playing.clear()
	_move_mouse(-1)
	voice.pedal = false


func _station_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and not key.echo:
		_on_key(key.physical_keycode, key.pressed)
	var click := event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		_move_mouse(_under(click.position) if click.pressed else -1)
	var motion := event as InputEventMouseMotion
	if motion != null and _mouse >= 0:
		var note := _under(motion.position)
		if note >= 0:
			_move_mouse(note)


func _on_key(code: Key, pressed: bool) -> void:
	if not pressed and _playing.has(code):
		keys.release(_playing[code])
		_playing.erase(code)
	elif code == KEY_SPACE:
		voice.pedal = pressed
	elif pressed and code in [KEY_LEFT, KEY_DOWN]:
		bottom = maxi(bottom - 12, 24)
	elif pressed and code in [KEY_RIGHT, KEY_UP]:
		bottom = mini(bottom + 12, 72)
	elif pressed:
		var note := note_for(code)
		if note >= 0 and note <= PianoVoice.HIGH:
			_playing[code] = note
			keys.press(note, randf_range(0.56, 0.68))


func note_for(code: Key) -> int:
	if code in LOWER:
		return bottom + LOWER.find(code)
	return bottom + 12 + UPPER.find(code) if code in UPPER else -1


func _move_mouse(note: int) -> void:
	if note == _mouse:
		return
	if _mouse >= 0:
		keys.release(_mouse)
	_mouse = note
	if note >= 0:
		keys.press(note, 0.62)


func _under(at: Vector2) -> int:
	var camera := get_viewport().get_camera_3d()
	var level := Plane(keys.global_basis.y.normalized(), keys.global_position)
	var hit: Variant = level.intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))
	return keys.note_at(keys.to_local(hit)) if hit != null else -1
