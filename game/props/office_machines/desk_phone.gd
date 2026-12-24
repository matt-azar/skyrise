class_name DeskPhone
extends Prop
## A desk phone. Lift the handset, wait for the tone and dial. Some numbers
## answer, and the ones on the other desks ring where they stand.
##
## The numbers are in data/office_machines.json, and what they say is in
## data/voices/office_machines.json.

const GROUP := &"desk_phones"
const VOICES := "office_machines/"
const KEYS := "123456789*0#"
const TILT := 0.21 # How the face of the phone leans, in radians.
const FACE := Vector3(0.035, 0.0545, 0.012) # Middle of the keys.
const STEP := Vector2(0.0235, 0.021)
const HANDSET := Vector3(-0.067, 0.066, 0.0)
const RINGS_BEFORE_ANSWER := 3
const RING_SECONDS := 4.0

## The extension, or the first of several when the prop repeats.
@export var extension := 100
## Lines in data/voices waiting to be heard.
@export var messages: Array = []

var dialed := ""
var heard := false

var _station: PropStation
var _handset: Node3D
var _cord: MeshInstance3D
var _tone: AudioStreamPlayer3D
var _voice: Voice
var _lamp: MeshInstance3D
var _lit_key: MeshInstance3D
var _queue: Array[String] = []
var _calling: DeskPhone
var _wait: Tween
var _ring: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	var words_in_name := String(name).split("_")
	if words_in_name.size() >= 3: # Copies count on from the first.
		extension += (words_in_name[-2].to_int() - 1) * 10 + words_in_name[-1].to_int() - 1
	_label_keys()
	_handset = pivot(HANDSET)
	_handset.rotation.x = TILT
	OfficeItems.add(_handset, OfficeItems.shared("handset", _handset_mesh))
	_cord = OfficeItems.add(self, OfficeItems.shared("phone cord", _cord_mesh.bind(Vector3(-0.067, 0.03, 0.095))))
	_lamp = OfficeItems.add(self, Blocks.rounded_mesh(Vector3(0.026, 0.006, 0.009), 0.002, "#5a3a18 r0.4"), _on_face(Vector3(0.034, 0.004, -0.078)))
	words(str(extension), 0.011, _on_face(Vector3(-0.018, 0.0045, -0.078)).origin, Color("d8d4c8"), "sign").rotation.x = -PI / 2.0 + TILT
	_station = station("Use the phone", "", Vector3(0.2, 0.09, 0.21), Vector3(0, 0.05, 0), Vector3(0.02, 0.36, 0.2), Vector3(0.012, 0.03, -0.004))
	_station.wants_mouse = true
	_station.pressed.connect(_input_from)
	_station.began.connect(_lift)
	_station.finished.connect(_hang_up)
	_show_lamp()


func capture() -> Variant:
	return heard


func restore(state: Variant) -> void:
	heard = bool(state)
	_show_lamp()


func has_message() -> bool:
	return not messages.is_empty() and not heard


## Presses one key: a digit, * or #.
func press_key(key: String) -> void:
	if not _station.in_use() or not KEYS.contains(key):
		return
	_flash(key)
	sound("phone_" + {"*": "star", "#": "hash"}.get(key, key), FACE, -16.0)
	if _calling != null or _voice != null and _voice.is_speaking() or dialed.length() >= 3 or not key.is_valid_int():
		return
	_play_tone("")
	dialed += key
	_station.say_hint(dialed)
	var numbers: Dictionary = OfficeItems.data().phones
	if dialed == str(extension):
		_after(0.8, func() -> void: _play_tone("loop_phone_busy"))
	elif numbers.has(dialed):
		_after(0.8, _connect.bind(numbers[dialed]))
	elif _find(dialed) != null:
		_after(0.8, _ring_other.bind(_find(dialed)))
	elif dialed.length() >= 3:
		_after(0.8, _connect.bind({"lines": ["wrong_number"], "rings": 0}))


## Rings here, because somebody called. Nobody is going to answer.
func ring(now: bool) -> void:
	if now and _ring == null:
		_ring = loop("loop_phone_ring", FACE, -2.0, 30.0)
		_ring.play()
	elif not now and _ring != null:
		_ring.queue_free()
		_ring = null
	_show_lamp()


func is_ringing() -> bool:
	return _ring != null


func _lift() -> void:
	dialed = ""
	ring(false)
	sound("phone_lift", HANDSET, -8.0)
	_cord.mesh = OfficeItems.shared("phone cord lifted", _cord_mesh.bind(Vector3(-0.2, 0.17, 0.12)))
	_move_handset(Transform3D(Basis.from_euler(Vector3(0.5, 0.35, 0.15)), Vector3(-0.2, 0.2, 0.04)))
	if has_message():
		_station.say_hint("[0]  Hear the message      [1] - [9]  Dial      [Esc]  Hang up")
	else:
		_station.say_hint("[0] - [9]  Dial      100  Front desk      700  Voicemail      [Esc]  Hang up")
	_after(0.45, func() -> void: _play_tone("loop_phone_dial"))


func _hang_up() -> void:
	if _wait != null:
		_wait.kill()
	_queue.clear()
	if _calling != null and is_instance_valid(_calling):
		_calling.ring(false)
	_calling = null
	if not is_inside_tree():
		return
	_play_tone("")
	if _voice != null:
		_voice.quiet()
	_cord.mesh = OfficeItems.shared("phone cord", _cord_mesh.bind(Vector3(-0.067, 0.03, 0.095)))
	_move_handset(Transform3D(Basis(Vector3.RIGHT, TILT), HANDSET))
	sound("phone_hang", HANDSET, -8.0)


func _input_from(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var code := (event as InputEventKey).physical_keycode
		if code >= KEY_0 and code <= KEY_9:
			press_key(str(code - KEY_0))
		elif code >= KEY_KP_0 and code <= KEY_KP_9:
			press_key(str(code - KEY_KP_0))
		elif code == KEY_KP_MULTIPLY:
			press_key("*")
	elif event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var key := _key_under((event as InputEventMouseButton).position)
		if not key.is_empty():
			press_key(key)


func _key_under(mouse: Vector2) -> String:
	var camera := get_viewport().get_camera_3d()
	var face := global_transform * _on_face(Vector3.ZERO)
	var hit: Variant = Plane(face.basis.y.normalized(), face.origin).intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if hit == null:
		return ""
	for i: int in KEYS.length():
		var away := (face.affine_inverse() * (hit as Vector3)) - _key_at(i)
		if absf(away.x) < STEP.x / 2.0 and absf(away.z) < STEP.y / 2.0:
			return KEYS[i]
	return ""


## Dialing 0 hears the messages of this phone, or the operator if there are none.
func _connect(number: Dictionary) -> void:
	var lines: Array = number.lines
	var rings := int(number.get("rings", 1))
	if dialed == "0" and has_message() or bool(number.get("voicemail", false)):
		lines = ["no_messages"] if messages.is_empty() else ["mailbox"] + messages
		heard = true
		_show_lamp()
		rings = 1
	_queue.assign(lines)
	if rings > 0:
		_play_tone("loop_phone_ringback")
	_after(maxf(rings * RING_SECONDS - 1.6, 0.05), func() -> void:
		_play_tone("")
		sound("click", HANDSET, -16.0, 0.8)
		_speak_next())
	fact("office.phone_" + dialed)


func _ring_other(other: DeskPhone) -> void:
	_calling = other
	other.ring(true)
	_play_tone("loop_phone_ringback")
	_after(RING_SECONDS * RINGS_BEFORE_ANSWER, func() -> void:
		if _calling != null:
			_calling.ring(false)
		_calling = null
		_play_tone("")
		sound("phone_lift", HANDSET, -20.0, 0.8)
		_queue.assign(["nobody"])
		_after(1.4, _speak_next))


func _speak_next() -> void:
	if _queue.is_empty():
		_after(0.7, func() -> void:
			dialed = ""
			_play_tone("loop_phone_dial"))
		return
	if _voice == null:
		_voice = Voice.add_to(self, HANDSET, -4.0)
		_voice.said.connect(func(_id: String) -> void:
			if _station.in_use():
				_after(0.5, _speak_next))
	_voice.speak(VOICES + _queue.pop_front())


func _find(number: String) -> DeskPhone:
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if node != self and str((node as DeskPhone).extension) == number:
			return node as DeskPhone
	return null


func _after(seconds: float, action: Callable) -> void:
	if _wait != null:
		_wait.kill()
	_wait = create_tween()
	_wait.tween_interval(seconds)
	_wait.tween_callback(action)


func _play_tone(id: String) -> void:
	if _tone != null:
		_tone.queue_free()
		_tone = null
	if not id.is_empty():
		_tone = loop(id, HANDSET, -20.0, 5.0)
		_tone.play()


func _show_lamp() -> void:
	var material: Material = null
	if has_message() or is_ringing():
		material = ShaderMaterial.new()
		(material as ShaderMaterial).shader = load("res://game/props/office_machines/blink.gdshader")
		(material as ShaderMaterial).set_shader_parameter("rate", 3.0 if is_ringing() else 0.8)
	_lamp.material_override = material


func _flash(key: String) -> void:
	if _lit_key == null:
		_lit_key = OfficeItems.add(self, Blocks.rounded_mesh(Vector3(0.0185, 0.004, 0.0155), 0.0018, "#ffb050 g0.9"))
	_lit_key.transform = _on_face(_key_at(KEYS.find(key)) + Vector3(0, 0.0032, 0))
	_lit_key.show()
	var fade := create_tween()
	fade.tween_interval(0.14)
	fade.tween_callback(_lit_key.hide)


func _move_handset(to: Transform3D) -> void:
	create_tween().tween_property(_handset, "transform", to, 0.3).set_trans(Tween.TRANS_SINE)


## A place on the sloping face, counted from the middle of the keys.
func _on_face(at: Vector3) -> Transform3D:
	var lean := Basis(Vector3.RIGHT, TILT)
	return Transform3D(lean, FACE + lean * at)


func _key_at(index: int) -> Vector3:
	return Vector3((index % 3 - 1) * STEP.x, 0, (floori(index / 3.0) - 1.5) * STEP.y)


func _handset_mesh() -> Mesh:
	return OfficeItems.merge([
		[Blocks.rounded_mesh(Vector3(0.036, 0.016, 0.15), 0.007, "plastic_black"), OfficeItems.at(0, 0.02, 0)],
		[Blocks.rounded_mesh(Vector3(0.048, 0.028, 0.05), 0.011, "plastic_black"), OfficeItems.at(0, 0.009, -0.076)],
		[Blocks.rounded_mesh(Vector3(0.048, 0.028, 0.05), 0.011, "plastic_black"), OfficeItems.at(0, 0.009, 0.076)],
	])


## A coiled cord from the handset to the side of the phone.
func _cord_mesh(end: Vector3) -> Mesh:
	var start := Vector3(-0.09, 0.02, 0.07)
	var path := PackedVector3Array()
	var middle := (start + end) / 2.0 + Vector3(-0.05, -0.01 if end.y < 0.1 else -0.08, 0.04)
	middle.y = maxf(middle.y, 0.01)
	for i: int in 121:
		var part := i / 120.0
		var along := start.lerp(middle, part).lerp(middle.lerp(end, part), part)
		var turn := part * TAU * 20.0
		path.append(along + Vector3(cos(turn), sin(turn), 0.0) * 0.0045 * sin(part * PI) ** 0.3)
	return Shapes.tube(path, 0.0014, Blocks.material("plastic_black"), 5)


## All twelve keys are one label, spaced so that each mark lands on its key.
func _label_keys() -> void:
	var font := Lettering.font("typed")
	var label := words("1   2   3\n4   5   6\n7   8   9\n*   0   #", 0.0098, Vector3.ZERO, Color("1c1d20"), "typed")
	label.pixel_size = STEP.x / font.get_string_size("1   ", HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x
	label.line_spacing = STEP.y / label.pixel_size - font.get_height(label.font_size)
	label.transform = _on_face(Vector3(0, 0.0034, 0)) * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO)
