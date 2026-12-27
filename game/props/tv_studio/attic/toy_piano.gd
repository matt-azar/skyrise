extends Prop
## A toy piano with eight white keys and five black ones. Letters or clicks play
## it. The show's tune, written on the sheet above it, wakes the moon.

const TUNE: Array[int] = [4, 7, 9, 7, 4, 2, 0]
const NOTES: Dictionary[Key, int] = {
	KEY_A: 0, KEY_W: 1, KEY_S: 2, KEY_E: 3, KEY_D: 4, KEY_F: 5, KEY_T: 6, KEY_G: 7, KEY_Y: 8, KEY_H: 9, KEY_U: 10, KEY_J: 11, KEY_K: 12,
	KEY_1: 0, KEY_2: 2, KEY_3: 4, KEY_4: 5, KEY_5: 7, KEY_6: 9, KEY_7: 11, KEY_8: 12,
}
const WHITE: Array[int] = [0, 2, 4, 5, 7, 9, 11, 12]
const TINTS: Array[String] = ["#c9652a r0.4", "#c79a3a r0.4", "#d8cf6a r0.4", "#5a9a58 r0.4", "#2f6f73 r0.4", "#3a5a9a r0.4", "#7a4a82 r0.4", "#c9652a r0.4"]
const TOP := 0.6

var played: Array[int] = []

var _keys: Dictionary[int, Node3D] = {}
var _station: PropStation


func _ready() -> void:
	for i: int in WHITE.size():
		var key := pivot(Vector3(-0.245 + i * 0.07, TOP - 0.028, -0.02))
		rounded(Vector3(0.066, 0.02, 0.19), 0.004, Vector3(0, 0, 0.095), "#efe8d6 r0.25", key)
		box(Vector3(0.03, 0.0015, 0.03), Vector3(0, 0.0105, 0.15), TINTS[i], key)
		_keys[WHITE[i]] = key
	for i: int in 13:
		if i in WHITE:
			continue
		var left := WHITE.find(i - 1)
		var key := pivot(Vector3(-0.21 + left * 0.07, TOP - 0.016, -0.02))
		rounded(Vector3(0.036, 0.026, 0.11), 0.005, Vector3(0, 0, 0.055), "#17161a r0.25", key)
		_keys[i] = key
	_station = station("Play the toy piano", "[A] to [K]  Play     [W] [E] [T] [Y] [U]  Black keys     Or click the keys     [Esc]  Stop",
			Vector3(0.66, 0.5, 0.36), Vector3(0, 0.62, 0.02), Vector3(0, 1.12, 0.42), Vector3(0, 0.6, 0.0))
	_station.wants_mouse = true
	_station.field_of_view = 60.0
	_station.pressed.connect(_pressed)
	_station.began.connect(func() -> void: played.clear())


func play_note(note: int) -> void:
	sound("tv_attic_toy_piano", Vector3(0, TOP, 0), -4.0, pow(2.0, note / 12.0))
	var key := _keys[note]
	key.rotation.x = 0.07
	create_tween().tween_property(key, "rotation:x", 0.0, 0.18)
	played.append(note)
	if played.size() > TUNE.size():
		played.pop_front()
	if played == TUNE:
		Facts.put("tv.attic_tune")
		get_tree().call_group(&"attic_moon", &"wake")
		get_tree().call_group(&"attic_music_box", &"answer")


func _pressed(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var code := (event as InputEventKey).physical_keycode
		if NOTES.has(code):
			play_note(NOTES[code])
	elif event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var note := _key_under((event as InputEventMouseButton).position)
		if note >= 0:
			play_note(note)


func _key_under(point: Vector2) -> int:
	var eye := get_viewport().get_camera_3d()
	var from := to_local(eye.project_ray_origin(point))
	var way := global_basis.inverse() * eye.project_ray_normal(point)
	if way.y > -0.01:
		return -1
	var hit := from + way * ((TOP - 0.012 - from.y) / way.y)
	if hit.z < -0.03 or hit.z > 0.18:
		return -1
	if hit.z < 0.09:
		for note: int in _keys:
			if not note in WHITE and absf(_keys[note].position.x - hit.x) < 0.02:
				return note
	var place := roundi((hit.x + 0.245) / 0.07)
	return WHITE[place] if place >= 0 and place < WHITE.size() else -1
