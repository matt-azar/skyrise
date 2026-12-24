class_name MoonSuitsHelmet
extends MoonSuitsProp
## What it is like inside the suit: the helmet's rim, breathing, a fan, a small readout, a lamp,
## a few words on the radio, and the wearer's own shadow on the ground. Nothing here runs out.

const LAMP := &"helmet_lamp"
const LINES := "moon_suits/"
const CALM := 4.6 # Seconds for one breath at rest, and after running.
const HARD := 1.9
const HIDDEN_ROOM := Vector3(0, -40, 0)

var is_lamp_on := false
## 0 at rest, 1 out of breath.
var effort := 0.0

var _base: MoonBase
var _player: Player
var _glass: CanvasLayer
var _rim: MeshInstance2D
var _panel: Control
var _heat: Label
var _air: Label
var _lamp_word: Label
var _on := 0.0 # How far the helmet is down.
var _fan: AudioStreamPlayer
var _breath: AudioStreamPlayer
var _radio: AudioStreamPlayer
var _streams: Dictionary[String, AudioStream] = {}
var _next := 1.0
var _is_in := true
var _light: SpotLight3D
var _look := 0.0
var _said: Array[String] = []
var _queue: Array[String] = []
var _wait := 0.0
var _outside := 0.0
var _hops := 0
var _figure: Node3D
var _limbs: Array[Node3D] = [] # Arms, thighs and shins, left then right.
var _stride := 0.0
var _swing := 0.0


func _ready() -> void:
	if not InputMap.has_action(LAMP):
		InputMap.add_action(LAMP, 0.2)
		var key := InputEventKey.new()
		key.physical_keycode = KEY_L
		InputMap.action_add_event(LAMP, key)
		var pad := InputEventJoypadButton.new()
		pad.button_index = JOY_BUTTON_DPAD_UP
		InputMap.action_add_event(LAMP, pad)
	for id: String in ["breath_in_0", "breath_in_1", "breath_out_0", "breath_out_1", "latch", "click", "squelch"]:
		_streams[id] = Sounds.stream("moon_suits_" + id)
	_make_glass()
	_make_figure()
	_fan = _speaker(-30.0)
	_fan.stream = Sounds.stream("loop_moon_suits_fan")
	_breath = _speaker(-19.0)
	_radio = _speaker(-9.0)
	remember()
	set_process(false)
	FloorManager.when_complete(_listen)


func _speaker(volume: float) -> AudioStreamPlayer:
	var made := AudioStreamPlayer.new()
	made.bus = &"Master" # Heard in the suit, where there is air.
	made.volume_db = volume
	add_child(made)
	return made


func _listen() -> void:
	_base = MoonBase.of(self) if is_inside_tree() else null
	if _base == null:
		return
	_player = _base.player()
	_base.suited_changed.connect(_wear)
	if _player != null:
		_player.hopped.connect(func() -> void:
			effort = minf(effort + 0.09, 1.0)
			_hops += 1
			if _hops == 14 and _base.suited and _base.is_outside():
				_say(["hop"]))
	if _base.suited:
		_wear(true)


func _exit_tree() -> void:
	if is_instance_valid(_light):
		_light.queue_free()


func _wear(on: bool) -> void:
	set_process(true)
	_play("latch", _radio, 0.95 if on else 1.1)
	if on:
		_fan.play()
		_next = 1.2
		_glass.show()
	else:
		_queue.clear()
		_shine(false)


# Inside the helmet

func _make_glass() -> void:
	_glass = CanvasLayer.new()
	_glass.layer = 0
	_glass.hide()
	add_child(_glass)
	_rim = MeshInstance2D.new()
	_glass.add_child(_rim)
	_panel = Control.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass.add_child(_panel)
	_air = _word(0, "AIR   PLENTY")
	_heat = _word(1, "")
	_lamp_word = _word(2, "")
	get_viewport().size_changed.connect(_shape_rim)
	_shape_rim()


func _word(row: int, text: String) -> Label:
	var label := Label.new()
	Lettering.apply(label, "terminal", 19, Color("a9f0b4"))
	label.position = Vector2(0, row * 20)
	label.text = text
	label.modulate.a = 0.85
	_panel.add_child(label)
	return label


## A frame that covers the corners and lets the rest be. It is only drawn where it is.
func _shape_rim() -> void:
	var size := get_viewport().get_visible_rect().size
	var middle := size / 2.0
	var bands: Array[Array] = [ # How far out, and its color
		[0.93, Color(0, 0, 0, 0.0)], [0.99, Color(0, 0, 0, 0.34)], [1.0, Color("4a5150")], [1.008, Color("aeb5b4")], [1.02, Color("727a78")], [1.032, Color("2c3130")], [1.07, Color("151817")], [1.7, Color("0a0c0c")]]
	const AROUND := 72
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var order := PackedInt32Array()
	for band: Array in bands:
		for i: int in AROUND:
			var a := TAU * i / AROUND
			var way := Vector2(cos(a), sin(a))
			var reach := pow(pow(absf(way.x), 3.0) + pow(absf(way.y), 3.0), -1.0 / 3.0) # Between an oval and a box
			points.append(middle + way * reach * Vector2(middle.x * 1.045, middle.y * 1.07) * float(band[0]))
			var tint: Color = band[1]
			if tint.a == 1.0:
				tint = tint.darkened(0.35 * maxf(way.y, 0.0)) # Lit from above
			colors.append(tint)
	for b: int in bands.size() - 1:
		for i: int in AROUND:
			var p := b * AROUND + i
			var q := b * AROUND + (i + 1) % AROUND
			order.append_array([p, q, p + AROUND, q, q + AROUND, p + AROUND])
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_COLOR] = colors
	surface[Mesh.ARRAY_INDEX] = order
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	_rim.mesh = made
	_panel.position = Vector2(size.x * 0.075, size.y * 0.80)


func _process(delta: float) -> void:
	var worn := _base != null and _base.suited
	_on = move_toward(_on, 1.0 if worn else 0.0, delta / 0.7)
	_glass.offset.y = -get_viewport().get_visible_rect().size.y * 1.35 * (1.0 - smoothstep(0.0, 1.0, _on))
	if not worn and _on <= 0.0:
		_glass.hide()
		_figure.hide()
		_fan.stop()
		set_process(false)
		return
	_fan.volume_db = -30.0 + linear_to_db(maxf(_on, 0.01))
	if not worn or _player == null:
		return
	var out := _base.is_outside()
	var speed := Vector2(_player.velocity.x, _player.velocity.z).length() if _player.station == null else 0.0
	effort = move_toward(effort, 1.0 if speed > 3.5 else 0.0, delta * (0.05 if speed > 3.5 else 0.035))
	_breathe(delta)
	_talk(delta, out)
	_pose(delta, out, speed)
	if is_lamp_on and not out:
		_shine(false)
	_panel.visible = _player.station == null
	_look -= delta
	if _look <= 0.0:
		_look = 0.5
		_read(out)


func _breathe(delta: float) -> void:
	_next -= delta
	if _next > 0.0:
		return
	var long := lerpf(CALM, HARD, effort)
	_next = long * (0.42 if _is_in else 0.58)
	_breath.volume_db = lerpf(-23.0, -13.0, effort)
	_play("breath_%s_%d" % ["in" if _is_in else "out", randi() % 2], _breath, lerpf(0.88, 1.25, effort) * randf_range(0.97, 1.03))
	_is_in = not _is_in


func _play(id: String, on: AudioStreamPlayer, pitch := 1.0) -> void:
	on.stream = _streams[id]
	on.pitch_scale = pitch
	on.play()


## True where the sun reaches the wearer.
func in_sunshine() -> bool:
	if _base.daylight < 0.05:
		return false
	var from := _player.camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from + MoonBase.SUN_AT * 120.0, 1, [_player.get_rid()])
	return _player.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _read(out: bool) -> void:
	if not out:
		_heat.text = "OUT   70 F"
	else:
		var sunny := in_sunshine()
		_heat.text = "OUT   %s F" % ("+214" if sunny else "-243")
		if not sunny and not is_lamp_on and "dark" not in _said and _base.daylight < 0.05:
			_say(["dark"])
	_lamp_word.text = "LAMP  ON" if is_lamp_on else "LAMP  [L]"
	_lamp_word.visible = out


# The lamp

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(LAMP) and not event.is_echo() and _base != null and _base.suited and _player.station == null and _base.is_outside():
		_shine(not is_lamp_on)
		_play("click", _radio)


func _shine(on: bool) -> void:
	is_lamp_on = on
	if on and not is_instance_valid(_light):
		_light = SpotLight3D.new()
		_light.position = Vector3(0.14, 0.12, 0.0)
		_light.light_color = Color("fff0d2")
		_light.light_energy = 5.0
		_light.spot_range = 24.0
		_light.spot_angle = 34.0
		_light.spot_angle_attenuation = 1.3
		_light.light_bake_mode = Light3D.BAKE_DISABLED
		_player.camera.add_child(_light)
	if is_instance_valid(_light):
		_light.visible = on
	_look = 0.0


# The radio

func _say(lines: Array[String]) -> void:
	if lines[0] in _said:
		return
	_said.append_array(lines)
	_queue.append_array(lines)


func _talk(delta: float, out: bool) -> void:
	if out:
		if _outside == 0.0:
			_player.hint_changed.emit("[Space]  Hop      [L]  Helmet lamp")
		_outside += delta
		if _outside > 7.0 and "porch_1" not in _said:
			_wait = 0.0
			_say(["porch_1", "porch_2", "porch_3"])
		if _outside > 420.0:
			_say(["late"])
	_wait -= delta
	if _queue.is_empty() or _wait > 0.0 or _player.station != null:
		return
	var line: String = _queue.pop_front()
	var words := Voice.text_of(LINES + line)
	var path := Voice.RECORDINGS + LINES + line + ".ogg"
	var long := 1.2 + words.length() * 0.06
	_play("squelch", _breath)
	_next = 0.9
	if ResourceLoader.exists(path):
		_radio.stream = load(path) as AudioStream
		_radio.pitch_scale = 1.0
		_radio.play()
		long = _radio.stream.get_length()
	Captions.say(self, words, long + 0.5)
	_wait = long + 0.7


# The shadow

func _make_figure() -> void:
	_figure = pivot(HIDDEN_ROOM)
	_figure.top_level = true
	_cast("shadow_body", Vector3.ZERO, _figure)
	for x: float in [-1.0, 1.0]:
		var arm := pivot(Vector3(0.22 * x, 1.33, 0), _figure)
		_cast("shadow_arm", Vector3.ZERO, arm).scale.x = x
		_limbs.append(arm)
	for x: float in [-1.0, 1.0]:
		var thigh := pivot(Vector3(0.11 * x, 0.92, 0), _figure)
		_cast("shadow_thigh", Vector3.ZERO, thigh)
		var shin := pivot(Vector3(0, -0.42, 0.02), thigh)
		_cast("shadow_shin", Vector3.ZERO, shin)
		_limbs.append_array([thigh, shin])
	_figure.hide()


func _cast(id: String, at: Vector3, parent: Node3D) -> MeshInstance3D:
	var made := MoonSuitsModels.add(self, id, at, parent)
	made.layers = City.OUTDOORS
	made.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	made.material_override = null
	made.visibility_range_end = 0.0
	return made


## Walks, runs and tucks its legs up with the player.
func _pose(delta: float, out: bool, speed: float) -> void:
	_figure.visible = out and _player.station == null
	if not _figure.visible:
		return
	var up := not _player.is_on_floor()
	_stride += speed * delta * 3.6
	_swing = lerpf(_swing, 0.0 if up else clampf(speed / 4.0, 0.0, 0.8), 1.0 - exp(-8.0 * delta))
	var eye := _player.camera.global_position
	_figure.global_transform = Transform3D(Basis(Vector3.UP, _player.yaw + PI), Vector3(eye.x, _player.global_position.y, eye.z))
	_figure.scale.y = clampf((eye.y - _player.global_position.y) / 1.67, 0.55, 1.05)
	var tuck := lerpf(_limbs[3].rotation.x, 1.0 if up else 0.12, 1.0 - exp(-5.0 * delta))
	for i: int in 2:
		var phase := sin(_stride + PI * i)
		_limbs[i].rotation = Vector3(phase * _swing * 0.9 - tuck * 0.35, 0, (-0.28 if i == 0 else 0.28) * tuck)
		_limbs[2 + i * 2].rotation.x = -phase * _swing - tuck * 0.55
		_limbs[3 + i * 2].rotation.x = maxf(tuck, _swing * (0.5 + 0.5 * cos(_stride + PI * i)))


func capture() -> Dictionary:
	return {"said": _said}


func restore(state: Dictionary) -> void:
	_said.assign(state.get("said", []))
