extends LiveInstrument
## A double bass on its stand, strings to the player. Each row of keys is one
## string, lowest at the bottom, and each key to the right is a half step up.
## The mouse plucks where it points: low for the open string, high on the neck
## to stop it there.

const OPEN: Array[int] = [28, 33, 38, 43]
const SAMPLES: Array[int] = [28, 33, 38, 43, 48]
const ACROSS: Array[float] = [-0.0285, -0.0095, 0.0095, 0.0285]
const NUT := 1.62
const BRIDGE := 0.66
const BOARD_END := 0.93
const FRONT := 0.152 # How far forward the strings are at the bridge.
const FRONT_TOP := 0.075
const ROWS: Array[Array] = [
	[KEY_Z, KEY_X, KEY_C, KEY_V, KEY_B, KEY_N, KEY_M, KEY_COMMA, KEY_PERIOD, KEY_SLASH],
	[KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H, KEY_J, KEY_K, KEY_L, KEY_SEMICOLON],
	[KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Y, KEY_U, KEY_I, KEY_O, KEY_P],
	[KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0],
]
const HIGHEST := 14

var _strings: Array[MeshInstance3D] = []
var _dots: Array[MeshInstance3D] = []
var _shake: PackedFloat32Array = [0, 0, 0, 0]
var _stops: PackedInt32Array = [0, 0, 0, 0]
var _layers: PackedInt32Array = [-1, -1, -1, -1]
var _phase := 0.0
var _held := -1
var _last := ""


func _ready() -> void:
	set_up("bass", 4, Vector3(0, 0.9, 0.12))
	var ids: Array[String] = []
	for sample: int in SAMPLES:
		ids.append("radio_bass_%d" % sample)
	load_sounds(ids)
	for i: int in 4:
		var from := _on_string(i, BRIDGE)
		var to := _on_string(i, NUT)
		var string := cylinder(0.0021 - i * 0.0003, from.distance_to(to), (from + to) / 2.0, "#d8c8a0 r0.35 m0.5")
		string.rotation.x = -atan2(from.z - to.z, to.y - from.y)
		string.rotation.z = -atan2(to.x - from.x, to.y - from.y)
		_strings.append(string)
		var dot := ball(0.008, Vector3.ZERO, "#ffb04a r0.4 g1.8")
		dot.hide()
		_dots.append(dot)
	instrument("Pluck the bass", Vector3(0.5, 1.3, 0.12), Vector3(0, 1.0, 0.16), Vector3(0, 1.24, 1.12), Vector3(0, 1.14, 0.1))
	set_process(false)


func pitch_of(data: Array) -> float:
	return OPEN[int(data[0])] + float(data[1]) if float(data[2]) > 0.0 else -1.0


## A note is [string, half steps up, loudness]. Loudness 0 lets it go.
func play(data: Array, layer: int) -> void:
	var string := clampi(int(data[0]), 0, 3)
	var steps := clampi(int(data[1]), 0, HIGHEST)
	var how_loud := float(data[2])
	if how_loud <= 0.0:
		if _stops[string] == steps:
			damp(string, 0.35)
			_shake[string] = minf(_shake[string], 0.25)
		return
	var midi := OPEN[string] + steps
	var sample := SAMPLES[clampi(roundi((midi - OPEN[0]) / 5.0), 0, SAMPLES.size() - 1)]
	var amp := get_tree().get_first_node_in_group(&"live_amp")
	var lift := 4.0 if amp != null and amp.get(&"on") else 0.0
	sing_on(string, "radio_bass_%d" % sample, linear_to_db(how_loud) + lift + 1.0, pow(2.0, (midi - sample) / 12.0))
	_pool[string].position = Vector3(0, 0.9, 0.12) if amp == null or lift == 0.0 else to_local((amp as Node3D).global_position + Vector3.UP * 0.4)
	_layers[string] = layer
	_stops[string] = steps
	_shake[string] = 1.0
	_dots[string].visible = steps > 0
	_dots[string].position = _on_string(string, _height(steps)) + Vector3(0, 0.012, 0.002)
	_last = note_name(midi)
	set_process(true)


func hush(layer: int) -> void:
	for string: int in 4:
		if _layers[string] == layer and _pool[string].playing:
			damp(string, 0.5)


## Which string and half step a key means: x is the string, or -1.
static func stop_for(code: int) -> Vector2i:
	for string: int in ROWS.size():
		var steps := ROWS[string].find(code)
		if steps >= 0:
			return Vector2i(string, steps)
	return Vector2i(-1, 0)


func _keys() -> String:
	return "Each row of keys is a string, lowest at the bottom.  Right is higher.  Or pluck with the mouse"


func _played(event: InputEvent) -> void:
	var stop := stop_for(key(event))
	var let_go := stop_for(key_up(event))
	if key(event) != 0 and stop.x >= 0:
		perform([stop.x, stop.y, snappedf(randf_range(0.8, 0.95), 0.01)])
	elif key_up(event) != 0 and let_go.x >= 0:
		perform([let_go.x, let_go.y, 0.0])
	elif clicked(event):
		var aimed := string_under(event as InputEventMouse)
		if aimed.x >= 0:
			_held = aimed.x
			perform([aimed.x, aimed.y, 0.9])
	elif unclicked(event) and _held >= 0:
		perform([_held, _stops[_held], 0.0])
		_held = -1
	elif event is InputEventMouseMotion and _held >= 0: # Dragged across the others.
		var aimed := string_under(event as InputEventMouse)
		if aimed.x >= 0 and aimed.x != _held:
			_held = aimed.x
			perform([aimed.x, aimed.y, 0.7])


func string_under(event: InputEventMouse) -> Vector2i:
	var at := under_mouse(event, Plane(Vector3.BACK, 0.12))
	if at == Vector3.INF or absf(at.x) > 0.09 or at.y < 0.5 or at.y > NUT + 0.1:
		return Vector2i(-1, 0)
	var string := clampi(roundi((at.x - ACROSS[0]) / (ACROSS[1] - ACROSS[0])), 0, 3)
	if at.y < BOARD_END:
		return Vector2i(string, 0)
	var steps := roundi(-12.0 * log((at.y - BRIDGE) / (NUT - BRIDGE)) / log(2.0))
	return Vector2i(string, clampi(steps, 0, HIGHEST))


func _process(delta: float) -> void:
	_phase += delta * 71.0
	var busy := false
	for string: int in 4:
		if _shake[string] <= 0.0:
			continue
		_shake[string] = _shake[string] * exp(-delta * 2.0) - delta * 0.02
		if _shake[string] <= 0.02:
			_shake[string] = 0.0
			_dots[string].hide()
		var wide := 1.0 + _shake[string] * 3.2 * (0.7 + 0.3 * sin(_phase + string))
		_strings[string].scale = Vector3(wide, 1, 1)
		busy = true
	if not busy:
		set_process(false)


func _height(steps: int) -> float:
	return BRIDGE + (NUT - BRIDGE) * pow(2.0, -steps / 12.0)


## A point on a string. The strings come together toward the nut.
func _on_string(string: int, height: float) -> Vector3:
	var up := inverse_lerp(BRIDGE, NUT, height)
	return Vector3(ACROSS[string] * lerpf(1.25, 0.62, up), height, lerpf(FRONT, FRONT_TOP, up))
