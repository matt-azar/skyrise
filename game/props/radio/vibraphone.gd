extends LiveInstrument
## A vibraphone of three octaves, F3 to F6. The mouse can strike any bar and
## run along them. The letter keys strike ten bars, with the raised ones on the
## number keys above, and A and D move the keys along.

const LOW := 53
const HIGH := 89
const TOP := 0.9
const PITCH_STEP := 0.0585
const SAMPLES: Array[int] = [53, 59, 65, 71, 77, 83, 89]
const LETTERS: Array[Key] = [KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Y, KEY_U, KEY_I, KEY_O, KEY_P]
const NUMBERS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0]
const TREMBLE_HERTZ := 5.1
## The station's tune, from the chart on the music stand.
const THEME: Array[int] = [64, 67, 69, 72, 71, 69, 67]

var motor := true
var pedal := true
var first := 4 # The plain bar under Q, counted from the lowest.

var _plain: Array[int] = []
var _bars: MultiMesh
var _rest: Dictionary[int, Transform3D] = {}
var _bounce: Dictionary[int, float] = {}
var _mallets: Array[Node3D] = []
var _hops: Array[Tween] = [null, null]
var _turn := 0
var _voices: Dictionary[int, int] = {} # Which voice each note rings on.
var _louds: PackedFloat32Array = []
var _layers: PackedInt32Array = []
var _labels: Array[Label3D] = []
var _shafts: Array[Node3D] = []
var _whirr: AudioStreamPlayer3D
var _phase := 0.0
var _dragged := -1
var _recent: Array[int] = []
var _jewel: StandardMaterial3D


func _ready() -> void:
	set_up("vibes", 18, Vector3(0, TOP, 0))
	remember()
	_louds.resize(18)
	_layers.resize(18)
	var ids: Array[String] = []
	for sample: int in SAMPLES:
		ids.append("radio_vibe_%d" % sample)
	load_sounds(ids)
	for midi: int in range(LOW, HIGH + 1):
		if midi % 12 in [0, 2, 4, 5, 7, 9, 11]:
			_plain.append(midi)
	_make_bars()
	for side: float in [-1.0, 1.0]:
		var mallet := pivot(_waiting(0 if side < 0 else 1))
		ball(0.017, Vector3.ZERO, "#8a2f22 r0.9" if side < 0 else "#1f4a4c r0.9", mallet)
		var stick := cylinder(0.0035, 0.36, Vector3(side * 0.05, 0.05, 0.17), "#c9a878 r0.5", mallet)
		stick.rotation = Vector3(PI / 2.0 - 0.28, side * 0.28, 0)
		_mallets.append(mallet)
	for row: float in [0.11, -0.13]:
		var shaft := pivot(Vector3(0, TOP - 0.045, row))
		box(Vector3(1.3, 0.03, 0.003), Vector3.ZERO, "#b8b4ac r0.35 m0.8", shaft)
		_shafts.append(shaft)
	_jewel = StandardMaterial3D.new()
	_jewel.emission_enabled = true
	_jewel.emission = Color("ffb04a")
	_jewel.albedo_color = Color("6a4418")
	ball(0.011, Vector3(0.71, 0.83, 0.2), "chrome").material_override = _jewel
	_whirr = loop("loop_radio_reels", Vector3(0.6, 0.8, 0), -34.0, 4.0)
	handle("Vibraphone motor", Vector3(0.12, 0.14, 0.14), Vector3(0.71, 0.8, 0.22), func(_player: Player) -> void: set_motor(not motor))
	instrument("Play the vibraphone", Vector3(1.25, 0.12, 0.62), Vector3(0, TOP + 0.02, 0), Vector3(0, 1.56, 0.66), Vector3(0, 0.88, -0.02))
	set_motor(true)


func capture() -> Variant:
	return {"motor": motor, "pedal": pedal, "first": first}


func restore(state: Variant) -> void:
	pedal = bool(state.pedal)
	first = int(state.first)
	set_motor(bool(state.motor))


func set_motor(now: bool) -> void:
	motor = now
	_jewel.emission_energy_multiplier = 1.8 if motor else 0.0
	if motor:
		if is_inside_tree():
			_whirr.play()
		set_process(true)
	else:
		_whirr.stop()


func pitch_of(data: Array) -> float:
	return float(data[0]) if float(data[1]) > 0.0 else -1.0


## A note is [pitch, loudness]. Loudness 0 is a finger laid on the bar.
func play(data: Array, layer: int) -> void:
	var midi := clampi(int(data[0]), LOW, HIGH)
	var how_loud := float(data[1])
	if how_loud <= 0.0:
		if _voices.has(midi):
			damp(_voices[midi], 0.18)
		return
	var sample := SAMPLES[clampi(roundi((midi - LOW) / 6.0), 0, SAMPLES.size() - 1)]
	if _voices.has(midi):
		damp(_voices[midi], 0.06) # The same bar cannot ring twice.
	var voice := sing("radio_vibe_%d" % sample, linear_to_db(how_loud) - 3.0, pow(2.0, (midi - sample) / 12.0))
	for other: int in _voices.keys():
		if _voices[other] == voice:
			_voices.erase(other)
	_voices[midi] = voice
	_louds[voice] = linear_to_db(how_loud) - 3.0
	_layers[voice] = layer
	_bounce[midi] = 1.0
	if layer < 0:
		_strike(midi)
	set_process(true)


func hush(layer: int) -> void:
	for voice: int in _pool.size():
		if _layers[voice] == layer and _pool[voice].playing:
			damp(voice, 0.5)


## The bar under a key, or -1.
func bar_for(code: int) -> int:
	var letter := LETTERS.find(code)
	if letter >= 0:
		return _plain[first + letter] if first + letter < _plain.size() else -1
	var number := NUMBERS.find(code)
	if number < 0 or first + number - 1 < 0 or first + number >= _plain.size():
		return -1
	var below := _plain[first + number - 1]
	return below + 1 if _plain[first + number] - below == 2 else -1


func _begin() -> void:
	super()
	_show_keys()


func _finish() -> void:
	_dragged = -1
	for label: Label3D in _labels:
		label.queue_free()
	_labels.clear()
	for side: int in 2:
		_glide(side, _waiting(side))


func _keys() -> String:
	return "Letters and numbers, or the mouse   [A] [D]  Move along   [Space]  Pedal %s   [S]  Motor %s" % [
			"down" if pedal else "up", "on" if motor else "off"]


func _played(event: InputEvent) -> void:
	var code := key(event)
	if code == KEY_SPACE:
		pedal = not pedal
		if not pedal:
			for midi: int in _voices:
				perform([midi, 0.0])
		sound("radio_tape_clunk", Vector3(0, 0.1, 0.2), -20.0, 0.7)
		describe()
	elif code == KEY_S:
		set_motor(not motor)
		sound("button", Vector3(0.7, 0.8, 0.2), -14.0)
		describe()
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		first = clampi(first + (1 if event.is_action_pressed(&"right") else -1), 0, _plain.size() - LETTERS.size())
		_show_keys()
	elif code != 0 and bar_for(code) >= 0:
		_hit(bar_for(code), randf_range(0.62, 0.78))
	elif key_up(event) != 0 and bar_for(key_up(event)) >= 0:
		_let_go(bar_for(key_up(event)))
	elif clicked(event):
		_dragged = _bar_under(event as InputEventMouse)
		if _dragged >= 0:
			_hit(_dragged, 0.75)
	elif unclicked(event):
		_let_go(_dragged)
		_dragged = -1
	elif event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT:
		var midi := _bar_under(event as InputEventMouse)
		if midi >= 0 and midi != _dragged:
			_let_go(_dragged)
			_dragged = midi
			_hit(midi, 0.5)


func _hit(midi: int, how_loud: float) -> void:
	perform([midi, snappedf(how_loud, 0.01)])
	_recent.append(midi)
	if _recent.size() > THEME.size():
		_recent.pop_front()
	if _recent == THEME:
		_recent.clear()
		get_tree().call_group(LISTENERS, &"heard_theme")


func _let_go(midi: int) -> void:
	if not pedal and midi >= 0:
		perform([midi, 0.0])


func _bar_under(event: InputEventMouse) -> int:
	# The raised bars lie on top, so they are asked first.
	for raised: bool in [true, false]:
		var at := under_mouse(event, Plane(Vector3.UP, TOP + (0.022 if raised else 0.0)))
		if at == Vector3.INF:
			return -1
		for midi: int in _rest:
			if (midi not in _plain) == raised:
				var bar := _rest[midi]
				var away := (at - bar.origin).abs()
				if away.x < PITCH_STEP * 0.5 and away.z < bar.basis.z.length() / 2.0 + 0.01:
					return midi
	return -1


func _process(delta: float) -> void:
	var busy := motor
	if motor:
		_phase = fmod(_phase + delta * TREMBLE_HERTZ, 1.0)
		for shaft: Node3D in _shafts:
			shaft.rotation.x = _phase * PI
	for voice: int in _pool.size():
		if _pool[voice].playing:
			busy = true
			if _fading[voice] == null or not _fading[voice].is_running():
				_pool[voice].volume_db = _louds[voice] + (2.6 * sin(TAU * _phase) - 1.0 if motor else 0.0)
	for midi: int in _bounce.keys():
		_bounce[midi] = _bounce[midi] - delta * 4.0
		var moved := _rest[midi]
		moved.origin.y -= maxf(_bounce[midi], 0.0) * 0.005 * absf(sin(_bounce[midi] * 14.0))
		_bars.set_instance_transform(midi - LOW, moved)
		_bars.set_instance_color(midi - LOW, _tint(midi).lerp(Color(1.0, 0.86, 0.6), maxf(_bounce[midi], 0.0) * 0.8))
		if _bounce[midi] <= 0.0:
			_bounce.erase(midi)
		busy = true
	if not busy:
		set_process(false)


func _make_bars() -> void:
	_bars = MultiMesh.new()
	_bars.transform_format = MultiMesh.TRANSFORM_3D
	_bars.use_colors = true
	var mesh := BoxMesh.new()
	var brass := StandardMaterial3D.new()
	brass.vertex_color_use_as_albedo = true
	brass.vertex_color_is_srgb = true
	brass.metallic = 0.85
	brass.roughness = 0.36
	mesh.material = brass
	_bars.mesh = mesh
	_bars.instance_count = HIGH - LOW + 1
	for midi: int in range(LOW, HIGH + 1):
		var along := (midi - LOW) / float(HIGH - LOW)
		var plain := midi in _plain
		var long := lerpf(0.3, 0.2, along)
		var x := 0.0
		if plain:
			x = (_plain.find(midi) - (_plain.size() - 1) / 2.0) * PITCH_STEP
		else:
			x = (_plain.find(midi - 1) + 0.5 - (_plain.size() - 1) / 2.0) * PITCH_STEP
		var at := Vector3(x, TOP + (0.0 if plain else 0.022) - 0.006, 0.115 if plain else -0.135)
		_rest[midi] = Transform3D(Basis.from_scale(Vector3(0.05, 0.012, long)), at)
		_bars.set_instance_transform(midi - LOW, _rest[midi])
		_bars.set_instance_color(midi - LOW, _tint(midi))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _bars
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	# The cords the bars hang on.
	for z: float in [0.03, 0.2, -0.06, -0.21]:
		box(Vector3(1.27, 0.004, 0.004), Vector3(0, TOP + (0.002 if z > 0 else 0.022), z), "#2a2320 r0.9")


func _tint(midi: int) -> Color:
	return Color(0.80, 0.66, 0.40) if midi in _plain else Color(0.72, 0.57, 0.33)


## Paints the keys' letters on the bars they strike.
func _show_keys() -> void:
	for label: Label3D in _labels:
		label.queue_free()
	_labels.clear()
	for list: Array in [LETTERS, NUMBERS]:
		for code: Key in list:
			var midi := bar_for(code)
			if midi < 0:
				continue
			var plain := midi in _plain
			var at := _rest[midi].origin + Vector3(0, 0.008, 0.075 if plain else -0.04)
			var label := words(OS.get_keycode_string(code), 0.026, at, Color("3a1c0c"), "sign")
			label.rotation.x = -PI / 2.0
			_labels.append(label)


func _waiting(side: int) -> Vector3:
	return Vector3(-0.16 if side == 0 else 0.16, TOP + 0.055, 0.2)


## The nearer hand strikes, unless it is the one that just did.
func _strike(midi: int) -> void:
	var x := _rest[midi].origin.x
	var side := 0 if absf(_mallets[0].position.x - x) < absf(_mallets[1].position.x - x) else 1
	if side == _turn and _hops[side] != null and _hops[side].is_running():
		side = 1 - side
	_turn = side
	var bar := _rest[midi].origin + Vector3(0, 0.024, 0.02)
	if _hops[side] != null:
		_hops[side].kill()
	_mallets[side].position = bar
	_hops[side] = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hops[side].tween_property(_mallets[side], "position", bar + Vector3(0, 0.07, 0.03), 0.16)


func _glide(side: int, to: Vector3) -> void:
	if _hops[side] != null:
		_hops[side].kill()
	if is_inside_tree():
		_hops[side] = create_tween().set_trans(Tween.TRANS_SINE)
		_hops[side].tween_property(_mallets[side], "position", to, 0.3)
