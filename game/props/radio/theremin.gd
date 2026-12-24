extends LiveInstrument
## A theremin: one hand's distance from the rod is the pitch, the other hand's
## height over the loop is the volume. Nothing is touched.
##
## Left switched on, it also notices anybody walking past.

const LOW := 45.0
const HIGH := 84.0
const SAMPLE_HERTZ := 220.5
const ROD := Vector3(0.335, 1.17, 0.0)
const RING := Vector3(-0.40, 1.0, 0.02)
const NOTICES := 1.9
const SCALES: Array[Dictionary] = [
	{"name": "Free", "notes": []},
	{"name": "Five notes", "notes": [0, 2, 4, 7, 9]},
	{"name": "White keys", "notes": [0, 2, 4, 5, 7, 9, 11]},
	{"name": "Old film", "notes": [0, 2, 4, 5, 8, 9, 11]},
	{"name": "Dream", "notes": [0, 2, 4, 6, 8, 10]},
]
const TELL_SECONDS := 0.07

var on := true
var scale_mode := 0
## Where the hands are: pitch across and volume up, both 0 to 1.
var hands := Vector2(0.4, 0.0)
var note := 57.0
var loud := 0.0

var _wanted := Vector2(0.4, 0.0)
## One voice for the player, then one for each layer of the tape.
var _tones: Array[AudioStreamPlayer3D] = []
var _goals: Array[Vector2] = []
var _heard: Array[Vector2] = []
var _wobble := 0.0
var _deep := 0.0
var _since_told := 0.0
var _told_loud := 0.0
var _rod_glow: StandardMaterial3D
var _ring_glow: StandardMaterial3D
var _motes: Array[MeshInstance3D] = []
var _needle: MeshInstance3D
var _name_label: Label3D
var _scale_label: Label3D
var _switch: Node3D
var _jewel: StandardMaterial3D
var _switch_handle: Interactable


func _ready() -> void:
	set_up("theremin", 0, Vector3.ZERO)
	remember()
	for i: int in LiveLoopDeck.LAYERS + 1:
		var tone := new_speaker(Vector3(0, 1.0, 0.1))
		tone.stream = Sounds.stream("loop_radio_theremin")
		_tones.append(tone)
		_goals.append(Vector2(57, 0))
		_heard.append(Vector2(57, 0))
	_rod_glow = _glow(Color("ffb04a"))
	cylinder(0.0048, 0.44, ROD + Vector3.UP * 0.0, "chrome").material_override = _rod_glow
	_ring_glow = _glow(Color("ff8a3c"))
	var ring_path: Array[Vector3] = []
	for i: int in 25:
		var angle := TAU * i / 24.0
		ring_path.append(RING + Vector3(cos(angle) * 0.105, 0, sin(angle) * 0.075))
	tube(ring_path, 0.0055, "chrome").material_override = _ring_glow
	for i: int in 2:
		var mote := ball(0.012, Vector3.ZERO, "#ffd9a0 r0.4 g1.6 a0.75")
		mote.hide()
		_motes.append(mote)
	var face := pivot(Vector3(0, 0.985, 0.103))
	face.rotation.x = -0.55
	for i: int in 4:
		words("C" + str(3 + i), 0.017, Vector3(_strip(48.0 + i * 12.0), 0.022, 0.001), Color("e8dcc0"), "sign", face)
	for semitone: int in range(int(LOW), int(HIGH) + 1):
		var tall := 0.012 if semitone % 12 in [0, 2, 4, 5, 7, 9, 11] else 0.006
		box(Vector3(0.0012, tall, 0.001), Vector3(_strip(semitone), 0.002 + tall / 2.0, 0), "#ffb04a r0.5 g0.8", face)
	_needle = box(Vector3(0.0025, 0.034, 0.002), Vector3(0, 0.01, 0.002), "#ff5030 r0.4 g1.6", face)
	_name_label = words("", 0.034, Vector3(-0.1, -0.032, 0.001), Color("ffb04a"), "terminal", face)
	_scale_label = words("FREE", 0.018, Vector3(0.07, -0.032, 0.001), Color("e8dcc0"), "sign", face)
	_switch = pivot(Vector3(0.235, 0.9, 0.125))
	cylinder(0.004, 0.026, Vector3(0, 0, 0.012), "chrome", _switch).rotation.x = PI / 2.0
	_jewel = _glow(Color("ff3a20"))
	ball(0.008, Vector3(0.2, 0.9, 0.125), "chrome").material_override = _jewel
	_switch_handle = handle("", Vector3(0.09, 0.07, 0.07), Vector3(0.225, 0.9, 0.15), func(_player: Player) -> void: switch(not on))
	instrument("Play the theremin", Vector3(0.66, 0.3, 0.2), Vector3(0, 1.0, 0.02), Vector3(0, 1.52, 0.86), Vector3(0, 1.08, 0))
	switch(true, true)


func capture() -> Variant:
	return {"on": on, "scale": scale_mode}


func restore(state: Variant) -> void:
	scale_mode = int(state.scale)
	_scale_label.text = String(SCALES[scale_mode].name).to_upper()
	switch(bool(state.on), true)


func switch(now: bool, instant := false) -> void:
	on = now
	_switch.rotation.x = -0.5 if on else 0.5
	_switch_handle.prompt = "Switch off" if on else "Switch on"
	_jewel.emission_energy_multiplier = 2.0 if on else 0.0
	if not instant:
		sound("button", Vector3(0.23, 0.9, 0.12), -12.0)
	set_process(true)


## The pitch for a hand at `across`, pulled toward the chosen scale.
func pitch_at(across: float) -> float:
	var free := lerpf(LOW, HIGH, clampf(across, 0.0, 1.0))
	var steps: Array = SCALES[scale_mode].notes
	if steps.is_empty():
		return free
	var best := free
	var nearest := INF
	for whole: int in range(floori(free) - 2, ceili(free) + 3):
		if posmod(whole, 12) in steps and absf(whole - free) < nearest:
			nearest = absf(whole - free)
			best = whole
	return lerpf(best, free, 0.06)


func pitch_of(data: Array) -> float:
	return float(data[0]) if float(data[1]) > 0.1 else -1.0


## The tape moves a voice of its own.
func play(data: Array, layer: int) -> void:
	if layer < 0:
		return
	var goal := Vector2(float(data[0]), float(data[1]))
	if _goals[layer + 1].y < 0.01 and _heard[layer + 1].y < 0.01:
		_heard[layer + 1].x = goal.x # A new phrase does not slide in from the last.
	_goals[layer + 1] = goal
	set_process(true)


func hush(layer: int) -> void:
	if layer + 1 < _goals.size():
		_goals[layer + 1].y = 0.0


func _begin() -> void:
	if not on:
		switch(true)
	_wanted = Vector2(0.4, 0.0)
	hands = _wanted
	loud = 0.0
	for mote: MeshInstance3D in _motes:
		mote.show()
	super()


func _finish() -> void:
	for mote: MeshInstance3D in _motes:
		mote.hide()
	_wanted.y = 0.0
	if _told_loud > 0.0:
		_tell(0.0)


func _keys() -> String:
	return "Move the mouse to play.  Right is higher, up is louder   [Space]  Tremble   [Q]  %s" % SCALES[scale_mode].name


func _played(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		var screen := get_viewport().get_visible_rect().size
		_wanted = Vector2(
				clampf(inverse_lerp(0.1, 0.9, motion.position.x / screen.x), 0.0, 1.0),
				clampf(inverse_lerp(0.86, 0.2, motion.position.y / screen.y), 0.0, 1.0))
	elif event.is_action_pressed(&"extra"):
		scale_mode = (scale_mode + 1) % SCALES.size()
		_scale_label.text = String(SCALES[scale_mode].name).to_upper()
		sound("click", Vector3(0, 0.95, 0.12), -14.0)
		describe()


func _process(delta: float) -> void:
	var playing := played.in_use()
	var goal := Vector2(note, 0.0)
	if playing:
		var stick := played.stick()
		_wanted = (_wanted + Vector2(stick.x * 0.45, -stick.y * 1.1) * delta).clamp(Vector2.ZERO, Vector2.ONE)
		hands = hands.lerp(_wanted, 1.0 - exp(-11.0 * delta))
		goal = Vector2(pitch_at(hands.x), hands.y if hands.y > 0.02 else 0.0)
		_deep = move_toward(_deep, 1.0 if played.is_held() else 0.0, delta * 3.0)
	elif on:
		goal = _notice()
	_goals[0] = goal
	var glide := 1.0 - exp(-(16.0 if SCALES[scale_mode].notes.is_empty() or not playing else 13.0) * delta)
	_wobble = fmod(_wobble + delta * lerpf(5.3, 6.2, _deep), 1.0)
	var busy := playing or on
	for i: int in _tones.size():
		_heard[i] = Vector2(lerpf(_heard[i].x, _goals[i].x, glide), lerpf(_heard[i].y, _goals[i].y, 1.0 - exp(-14.0 * delta)))
		busy = _voice(i) or busy
	note = _heard[0].x
	loud = _heard[0].y
	if playing:
		_since_told += delta
		if _since_told >= TELL_SECONDS and (loud > 0.02 or _told_loud > 0.0):
			_since_told = 0.0
			_tell(loud if loud > 0.02 else 0.0)
	_show(playing)
	if not busy:
		set_process(false)


func _tell(how_loud: float) -> void:
	_told_loud = how_loud
	perform([snappedf(note, 0.01), snappedf(how_loud, 0.01)])


## Sets one voice's pitch and volume. True while it can be heard.
func _voice(i: int) -> bool:
	var tone := _tones[i]
	var how_loud := _heard[i].y
	if how_loud < 0.008:
		if tone.playing:
			tone.stop()
		return false
	var depth := lerpf(0.16, 0.55, _deep if i == 0 else 0.2) * smoothstep(0.05, 0.5, how_loud)
	var pitch := _heard[i].x + sin(TAU * _wobble + i) * depth
	tone.pitch_scale = hertz(pitch) / SAMPLE_HERTZ
	# High notes carry further, so they get a little less.
	tone.volume_db = linear_to_db(pow(how_loud, 1.5)) - 5.0 - maxf(pitch - 62.0, 0.0) * 0.22 - (3.0 if i > 0 else 0.0)
	if not tone.playing:
		tone.bus = room_bus()
		tone.play()
	return true


## Somebody is near: a thin note that rises as they come closer.
func _notice() -> Vector2:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.station != null:
		return Vector2(note, 0.0)
	var away := to_local(player.global_position)
	var near := 1.0 - Vector2(away.x, away.z).length() / NOTICES
	if near <= 0.0:
		return Vector2(LOW + 4.0, 0.0)
	return Vector2(LOW + 4.0 + near * 34.0, minf(near * 0.5, 0.2))


func _show(playing: bool) -> void:
	_rod_glow.emission_energy_multiplier = (0.15 + inverse_lerp(LOW, HIGH, note) * 1.6 * smoothstep(0.0, 0.2, loud)) if on else 0.0
	_ring_glow.emission_energy_multiplier = (0.15 + loud * 1.6) if on else 0.0
	_needle.position.x = _strip(clampf(note, LOW, HIGH))
	if not playing:
		if not _name_label.text.is_empty():
			_name_label.text = ""
		return
	var spelled := note_name(note)
	if _name_label.text != spelled:
		_name_label.text = spelled
	_motes[0].position = ROD + Vector3(-0.05 - (1.0 - hands.x) * 0.34, -0.02 + sin(TAU * _wobble) * 0.004 * (1.0 + _deep), 0.03)
	_motes[1].position = RING + Vector3(0, 0.03 + hands.y * 0.27, 0)


func _strip(at: float) -> float:
	return lerpf(-0.17, 0.17, inverse_lerp(LOW, HIGH, at))


func _glow(tint: Color) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = Color(0.75, 0.72, 0.68)
	made.metallic = 0.9
	made.roughness = 0.22
	made.emission_enabled = true
	made.emission = tint
	made.emission_energy_multiplier = 0.0
	return made
