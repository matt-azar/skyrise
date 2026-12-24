extends Prop
## The listening counter. Put a record on and the whole shop hears it.
## The record with no label plays back what was done in the shop.

const Squash := preload("res://game/props/mall/west16/squash.gd")
const Records := preload("res://game/props/mall/west16/records.gd")
const PLATTER := Vector3(-0.06, 1.075, 0.02)
const PIVOT := Vector3(0.2, 1.115, -0.11)
const SPEEDS: Array[Array] = [["33", 1.0], ["45", 1.35], ["16", 0.7]]
const BARS := 14

var record := -1
var playing := false
var speed := 0
var volume := 2

var _station: PropStation
var _disc: Node3D
var _label: MeshInstance3D
var _arm: Node3D
var _speaker: AudioStreamPlayer3D
var _crackle: AudioStreamPlayer3D
var _voice: Voice
var _lights: ShaderMaterial
var _swap: Interactable
var _words: Label3D
var _clock := 0.0
var _length := 100.0
var _queue: Array[String] = []
var _wait := 0.0
var _then: Array[Array] = [] # [second, what to do], for the plain record.
var _check := 0.0


func _ready() -> void:
	add_to_group(Records.DECK)
	remember()
	cylinder(0.165, 0.022, PLATTER - Vector3(0, 0.014, 0), "#8a8c94 r0.3 m0.8")
	_disc = pivot(PLATTER)
	cylinder(0.152, 0.004, Vector3.ZERO, "#0c0c0e r0.22", _disc)
	for i: int in 3:
		lathe([Vector2(0.075 + i * 0.026, 0), Vector2(0.076 + i * 0.026, 0.0012), Vector2(0.079 + i * 0.026, 0.0012), Vector2(0.08 + i * 0.026, 0)], Vector3(0, 0.0015, 0), "#26262a r0.15", _disc)
	_label = cylinder(0.05, 0.0052, Vector3.ZERO, "#ffffff r0.6", _disc)
	box(Vector3(0.03, 0.001, 0.008), Vector3(0.022, 0.0032, 0.012), "#26262a r0.6", _disc)
	_disc.hide()
	cylinder(0.022, 0.05, PIVOT - Vector3(0, 0.015, 0), "chrome")
	_arm = pivot(PIVOT)
	tube([Vector3(0, 0, -0.05), Vector3(0, 0, 0.16), Vector3(0.012, -0.006, 0.23)], 0.004, "chrome", _arm)
	box(Vector3(0.018, 0.012, 0.03), Vector3(0.014, -0.012, 0.235), "#1d1f24 r0.4", _arm)
	cylinder(0.014, 0.03, Vector3(0, 0, -0.055), "chrome", _arm).rotation.x = PI / 2.0
	Squash.parts(self)
	Squash.parts(_disc, [_label])
	Squash.parts(_arm)
	_speaker = loop("loop_mall_rec_five", Vector3(0, 1.5, 0.2), -7.0, 24.0)
	_speaker.unit_size = 6.0
	_crackle = loop("loop_mall_crackle", Vector3(0, 1.3, 0.2), -16.0, 9.0)
	_voice = Voice.add_to(self, Vector3(0, 1.5, 0.2), -2.0)
	_voice.said.connect(func(_id: String) -> void: _wait = 0.8)
	var glass := QuadMesh.new()
	glass.size = Vector2(0.86, 0.2)
	_lights = ShaderMaterial.new()
	_lights.shader = load("res://game/props/mall/west16/levels.gdshader")
	glass.material = _lights
	part(glass, Vector3(0, 1.4, -0.168))
	_words = words("", 0.04, Vector3(0, 1.235, -0.166), Color("ffc060"), "terminal")
	_swap = handle("", Vector3(0.36, 0.14, 0.36), PLATTER + Vector3(0, 0.05, 0), _on_platter)
	_station = station("Work the turntable", "", Vector3(0.7, 0.16, 0.12), Vector3(0, 1.02, 0.26), Vector3(0.02, 1.62, 0.5), Vector3(0.02, 1.16, -0.06))
	_station.pressed.connect(_on_key)
	_show()


func capture() -> Variant:
	return {"record": record, "playing": playing, "speed": speed, "volume": volume}


func restore(state: Variant) -> void:
	record = clampi(int(state.get("record", -1)), -1, Records.WHITE)
	speed = clampi(int(state.get("speed", 0)), 0, SPEEDS.size() - 1)
	volume = clampi(int(state.get("volume", 2)), 0, 4)
	if bool(state.get("playing", false)) and record >= 0:
		start()
	_show()


## Somebody called the request line.
func request() -> int:
	record = (record + randi_range(1, 9)) % 10 if record < 10 else randi_range(0, 9)
	start()
	return record


func put_on(which: int) -> void:
	record = which
	sound("page", PLATTER, -8.0, 0.7)
	start()


func start() -> void:
	stop(true)
	if record < 0:
		return
	playing = true
	_clock = -1.4 # The arm has to get there.
	_queue.clear()
	_then.clear()
	_wait = 0.0
	_length = 90.0
	if record == Records.WHITE:
		_remember()
	elif Records.STOCK[record].has("queue"):
		_queue.assign(Records.STOCK[record].queue)
		_length = 45.0
	sound("mall_needle_drop", PLATTER, -6.0)
	Records.overheard("mall_needle_drop")
	_show()


func stop(quietly := false) -> void:
	if playing and not quietly:
		sound("mall_needle_lift", PLATTER, -8.0)
	playing = false
	_speaker.stop()
	_crackle.stop()
	_voice.quiet()
	_queue.clear()
	_then.clear()
	_show()


func _on_platter(player: Player) -> void:
	var carried := Hands.of(player).item
	if carried != null and carried.id == Records.ID:
		var before := record
		var which := int(carried.data.record)
		Hands.of(player).discard()
		put_on(which)
		if before >= 0:
			Hands.of(player).take(Records.held(before))
	elif record >= 0:
		stop()
		Hands.of(player).take(Records.held(record))
		record = -1
	else:
		Captions.say(self, "Nothing on it. The bins are behind you.")
	_show()


func _on_key(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire"):
		if record < 0:
			Captions.say(self, "There is no record on.")
		elif playing:
			stop()
		else:
			start()
	elif event.is_action_pressed(&"extra") or Captions.picked(event) == 0:
		speed = (speed + 1) % SPEEDS.size()
		sound("switch", PLATTER, -12.0)
	elif event.is_action_pressed(&"left"):
		_nudge(-6.0)
	elif event.is_action_pressed(&"right"):
		_nudge(6.0)
	elif event.is_action_pressed(&"forward"):
		volume = mini(volume + 1, 4)
	elif event.is_action_pressed(&"back"):
		volume = maxi(volume - 1, 0)
	_show()


func _nudge(by: float) -> void:
	if not playing or record == Records.WHITE:
		return
	_clock = clampf(_clock + by, 0.0, _length - 1.0)
	sound("mall_needle_drop", PLATTER, -10.0, 1.3)
	if _speaker.playing:
		_speaker.seek(fposmod(_speaker.get_playback_position() + by, _speaker.stream.get_length()))


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 0.25
		var carrying := Hands.has(self, Records.ID)
		_swap.prompt = "Play " + Records.short_name(int(Hands.carried(self).data.record)) if carrying else ("Take the record off" if record >= 0 else "Look at the turntable")
	var turn := float(SPEEDS[speed][1])
	var angle := 0.12 # Resting.
	if playing:
		_disc.rotate_y(-delta * 3.49 * turn)
		_clock += delta * turn
		if _clock > 0.0 and not _crackle.playing:
			_crackle.play()
			if record < Records.WHITE and Records.STOCK[record].has("music"):
				Records.last_music = Records.STOCK[record].music
				_speaker.stream = Sounds.stream("loop_mall_rec_" + Records.last_music)
				_speaker.play()
		if _clock > 0.0:
			angle = lerpf(0.57, 0.95, clampf(_clock / _length, 0.0, 1.0))
			_play_next(delta)
			if _clock > _length and _queue.is_empty() and not _voice.is_speaking():
				stop()
	_arm.rotation.y = lerp_angle(_arm.rotation.y, -angle, 1.0 - exp(-5.0 * delta))
	_arm.rotation.x = lerpf(_arm.rotation.x, 0.0 if playing and _clock > -0.3 else -0.07, 1.0 - exp(-7.0 * delta))
	var levels := PackedFloat32Array()
	levels.resize(BARS)
	if playing and _clock > 0.0:
		var loud := 1.0 if _speaker.playing or _voice.playing else 0.12
		var beat := _clock * 7.0
		for i: int in BARS:
			levels[i] = clampf(loud * (0.42 + 0.3 * sin(beat * (0.6 + i * 0.13) + i * 1.7) + 0.25 * sin(beat * 2.3 + i * i)) * (1.15 - i * 0.045), 0.03, 1.0)
	_lights.set_shader_parameter(&"levels", levels)


func _play_next(delta: float) -> void:
	while not _then.is_empty() and _clock >= float(_then[0][0]):
		(_then.pop_front()[1] as Callable).call()
	if _queue.is_empty() or _voice.is_speaking():
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_speaker.stop()
	var item: String = _queue.pop_front()
	var what := item.substr(2)
	match item[0]:
		"v":
			_voice.speak("mall_west16/" + what)
			_wait = 0.6
		"s":
			sound(what, Vector3(0, 1.4, 0.2), -6.0, float(SPEEDS[speed][1]))
			_wait = 1.3
		"l":
			_speaker.stream = Sounds.stream(what)
			_speaker.play()
			_wait = 7.0
	_tune()


## Steps on the hall floor. A pause. Then the shop, as it was.
func _remember() -> void:
	var t := 1.0
	for i: int in 7:
		_then.append([t, _faint.bind("step_hard_%d" % (i % 8), 0.92, -17.0 + i)])
		t += 0.62
	t += 1.6
	var last := -1.0
	for event: Array in Records.heard:
		t += 0.5 if last < 0.0 else clampf(float(event[0]) - last, 0.12, 1.3)
		last = event[0]
		_then.append([t, _faint.bind(event[1], float(event[2]) * 0.96, -12.0)])
	t += 1.4
	_then.append([t, func() -> void:
		_speaker.stream = Sounds.stream("loop_mall_rec_" + Records.last_music)
		_speaker.volume_db = -24.0
		_speaker.pitch_scale = 0.93
		_speaker.play()])
	t += 14.0
	_then.append([t, func() -> void: _speaker.stop()])
	t += 1.5
	for i: int in 4: # Nearer.
		_then.append([t, _faint.bind("step_hard_%d" % (7 - i), 0.92, -11.0 + i * 3.0)])
		t += 0.74
	_length = t + 5.0


func _faint(id: String, pitch: float, loud: float) -> void:
	sound(id, Vector3(0, 1.5, 0.2), loud, pitch)


func _tune() -> void:
	var turn := float(SPEEDS[speed][1])
	_speaker.pitch_scale = turn
	_voice.pitch_scale = turn
	_crackle.pitch_scale = turn
	if record != Records.WHITE:
		_speaker.volume_db = [-60.0, -18.0, -8.0, -3.0, 1.0][volume]
	_voice.volume_db = [-60.0, -8.0, -2.0, 1.0, 3.0][volume]


func _show() -> void:
	_tune()
	_disc.visible = record >= 0
	if record >= 0:
		_label.material_override = Blocks.material("#f2eee2 r0.7" if record == Records.WHITE else String(Records.STOCK[record].label) + " r0.6")
	_words.text = "NO RECORD" if record < 0 else ("" if record == Records.WHITE else String(Records.STOCK[record].by).to_upper())
	_station.say_hint("[Space]  Needle %s      [A] [D]  Skip      [W] [S]  Volume %d      [Q]  Speed %s      [Esc]  Leave" % ["up" if playing else "down", volume, SPEEDS[speed][0]])
