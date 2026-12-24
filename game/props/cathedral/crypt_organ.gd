class_name CathedralCryptOrgan
extends Prop
## The echo organ: a small chest organ in a dark corner of the crypt, one keyboard of four octaves,
## three stops of wood and a lever for the bellows. The player sits at +Z.
##
## The great organ's stop with no name sounds here. When the player up there stops and waits, it
## answers with the end of what they played. Left alone in the crypt it plays a few notes by
## itself, writes them down, and waits for them to be played back. It never does so watched.

const LOW := 36 # C to C
const HIGH := 84
const PITCH := 0.0236
const WHITE := Vector3(0.0222, 0.018, 0.142)
const BLACK := Vector3(0.0115, 0.018, 0.09)
const KEYS_AT := Vector3(0, 0.77, 0.50) # The front edge of the keyboard's middle
const TOP_SAMPLE := 96 # As in tools/audio/cathedral_crypt.py
const SAMPLES := 6
## Name on the slider, semitones up, loudness
const STOPS: Array[Array] = [["Flute", 0, -4.0], ["Small\nflute", 12, -11.0], ["Twelfth", 19, -17.0]]
const LEAK := 0.02 # Wind lost in a second, and more for every note
const NOTE_LEAK := 0.012
const PUMP := 0.36
const PUMP_SECONDS := 0.55
const LEVER := Vector3(0.62, 0.72, 0.30)
## What it plays, and how it goes on once it has been answered. Our own.
const PHRASES: Array[Array] = [
	[[62, 65, 67, 69, 67, 62], [69, 72, 70, 69, 67, 65, 64, 62]],
	[[67, 69, 71, 74, 71, 67], [76, 74, 71, 69, 71, 67]],
	[[60, 64, 67, 65, 64, 62, 60], [69, 67, 65, 64, 65, 62, 60]],
	[[69, 67, 65, 64, 62], [65, 64, 62, 60, 58, 57, 62]],
]
const NAMES: Array[String] = ["C", "C sharp", "D", "E flat", "E", "F", "F sharp", "G", "A flat", "A", "B flat", "B"]
const BEAT := 0.62
const MOST := 7 # Notes it answers the great organ with
const FIRST_WAIT := 14.0
const WAIT := 55.0

var wind := 0.0
var drawn: Array[bool] = [true, false, false]
var bottom := 48
var phrase := 0 ## Which it plays next
var waiting := false ## It has played, and nobody has answered yet
var answered := 0

var _station: PropStation
var _whites: MultiMesh
var _blacks: MultiMesh
var _places: Array[Vector3] = []
var _angles := PackedFloat32Array()
var _down: Dictionary[int, bool] = {}
var _by_key: Dictionary[Key, int] = {}
var _mouse := -1
var _knobs: Array[Node3D] = []
var _lever: Node3D
var _pumped := 0.0
var _speaker: AudioStreamPlayer3D
var _pipes: AudioStreamPlaybackPolyphonic
var _files: Dictionary[int, AudioStream] = {}
var _sounding: Dictionary[int, Array] = {} # By note: [stream id, loudness] for each stop
var _dying: Array[Array] = [] # [stream id, loudness, seconds left]
var _echo: Array[int] = [] # Notes it still has to play by itself
var _echo_note := -1
var _echo_left := 0.0
var _seen_stops_it := true
var _played: Array[int] = []
var _alone := 0.0
var _slip: Label3D
var _idle := 0.0


func _ready() -> void:
	remember()
	_whites = _keys(WHITE, "#d9cfb6 r0.4", 29)
	_blacks = _keys(BLACK, "#15110e r0.4", 20)
	_angles.resize(HIGH - LOW + 1)
	var white := 0
	var black := 0
	var wide := 29 * PITCH
	for note: int in range(LOW, HIGH + 1):
		if PianoKeys.is_black(note):
			_places.append(Vector3(-wide / 2.0 + white * PITCH, 0.0105, black))
			black += 1
		else:
			_places.append(Vector3(-wide / 2.0 + (white + 0.5) * PITCH, 0, white))
			white += 1
	for note: int in range(LOW, HIGH + 1):
		_place(note)
	for note: int in range(55, 77): # Somebody once inked their names on, for a beginner.
		if not PianoKeys.is_black(note):
			var ink := words(NAMES[note % 12], 0.0135, KEYS_AT + Vector3(_places[note - LOW].x, 0.0015, -0.024), Color("2a3352"), "hand")
			ink.rotation.x = -PI / 2.0
			ink.visibility_range_end = 2.5
	for i: int in STOPS.size():
		var knob := pivot(_knob_place(i))
		var arm := box(Vector3(0.014, 0.05, 0.014), Vector3(0, -0.02, 0), "#33231a r0.6", knob)
		arm.visibility_range_end = 9.0
		ball(0.015, Vector3(0, 0.012, 0), "#d9cfb6 r0.4", knob)
		words(STOPS[i][0], 0.017, Vector3(_knob_place(i).x + 0.008, 0.852, 0.3425), Color("d9cfb6"), "serif_italic").visibility_range_end = 4.0
		_knobs.append(knob)
	_lever = pivot(LEVER)
	cylinder(0.014, 0.52, Vector3(0, 0, 0.2), "cathedral_oak_loose", _lever).rotation.x = PI / 2.0
	cylinder(0.019, 0.13, Vector3(0, 0, 0.42), "#5a3a22 r0.45", _lever).rotation.x = PI / 2.0
	_speaker = AudioStreamPlayer3D.new()
	var many := AudioStreamPolyphonic.new()
	many.polyphony = 32
	_speaker.stream = many
	_speaker.bus = Sounds.ROOM_BUS
	_speaker.unit_size = 7.0
	_speaker.max_distance = 75.0 # Up in the organ loft it is very faint.
	_speaker.position = Vector3(0, 1.3, 0.1)
	add_child(_speaker)
	_station = station("Play the little organ", "[Space]  Pump      [Z] to [/] and [Q] to [P]  Play      [Left] [Right]  Octave      Click a stop to draw it",
			Vector3(0.74, 0.16, 0.24), KEYS_AT + Vector3(0, 0.02, -0.02), Vector3(0, 1.26, 1.08), Vector3(0, 0.93, 0.18))
	_station.wants_mouse = true
	_station.field_of_view = 60.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		_stop_echo()
		set_process(true))
	_station.finished.connect(_let_go)
	handle("Pump the bellows", Vector3(0.14, 0.2, 0.3), LEVER + Vector3(0.02, 0.02, 0.38), func(_player: Player) -> void: pump())
	handle("Look at the scratches", Vector3(0.05, 0.4, 0.34), Vector3(-0.60, 0.42, 0.22), func(_player: Player) -> void:
		Captions.say(self, "The boys and girls who pumped it cut their marks here. T.H. 1802. J.R. 1841. M.B., a year too worn to read. And Ivy, every time."))
	_slip = words("", 0.021, Vector3(0.12, 1.085, 0.338), Color("2a3352"), "hand")
	_slip.rotation.x = -0.2
	_slip.visibility_range_end = 4.0
	_slip.width = 700
	_slip.autowrap_mode = TextServer.AUTOWRAP_WORD
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_wait)
	add_child(timer)
	_alone = WAIT - FIRST_WAIT
	_show()
	set_process(false)
	FloorManager.when_complete(func() -> void:
		var here := Cathedral.of(self)
		if here != null:
			here.news.connect(_on_news))


func _keys(size: Vector3, paint: String, count: int) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Blocks.rounded_mesh(size, 0.0016, paint)
	many.instance_count = count
	many.custom_aabb = AABB(Vector3(-0.36, -0.06, -0.17), Vector3(0.72, 0.1, 0.19))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.position = KEYS_AT
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = 16.0
	add_child(node)
	return many


func _place(note: int) -> void:
	var place := _places[note - LOW]
	var black := PianoKeys.is_black(note)
	var size := BLACK if black else WHITE
	var turn := Basis(Vector3.RIGHT, _angles[note - LOW])
	var hinge := Vector3(place.x, place.y - size.y / 2.0, -WHITE.z - 0.05)
	(_blacks if black else _whites).set_instance_transform(int(place.z), Transform3D(turn, hinge + turn * Vector3(0, 0, 0.05 + size.z / 2.0)))


func _knob_place(i: int) -> Vector3:
	return Vector3(-0.33 + 0.1 * i, 0.93, 0.315)


# --- Wind and pipes ----------------------------------------------------------------------------------

func hold(note: int) -> void:
	if note < LOW or note > HIGH or _down.has(note):
		return
	_down[note] = true
	set_process(true)
	_sound(note)
	if wind > 0.05:
		_listen(note)


func release(note: int) -> void:
	if _down.erase(note):
		_end(note, 0.09)


func _end(note: int, seconds: float) -> void:
	for pipe: Array in _sounding.get(note, []):
		_dying.append([pipe[0], pipe[1], seconds])
	_sounding.erase(note)


func is_sounding(note: int) -> bool:
	return _sounding.has(note)


func pump() -> void:
	if _pumped > 0.0:
		return
	_pumped = PUMP_SECONDS
	wind = minf(wind + PUMP, 1.0)
	sound("cathedral_crypt_pump", LEVER, -14.0, randf_range(0.94, 1.06))
	set_process(true)


func draw_stop(i: int, out: bool) -> void:
	drawn[i] = out
	sound("cathedral_crypt_stop", _knob_place(i), -10.0, 1.0 + i * 0.04)
	_show()
	for note: int in _sounding.keys():
		_end(note, 0.05)
		_sound(note)


func _show() -> void:
	for i: int in STOPS.size():
		_knobs[i].position = _knob_place(i) + (Vector3(0.03, 0, 0) if drawn[i] else Vector3.ZERO)
	_slip.text = "\n".join([_written(), "Your turn."]) if waiting else ""


## The names of the notes it is waiting for.
func _written() -> String:
	var names := PackedStringArray()
	for note: int in PHRASES[phrase][0]:
		names.append(NAMES[note % 12])
	return "   ".join(names)


func _sound(note: int, by_itself := false) -> void:
	if _pipes == null or not _speaker.playing:
		_speaker.play()
		_pipes = _speaker.get_stream_playback() as AudioStreamPlaybackPolyphonic
	_idle = 0.0
	var pipes: Array = []
	for i: int in STOPS.size():
		if not (drawn[i] if not by_itself else i == 0):
			continue
		var wanted := note + int(STOPS[i][1])
		var own := clampi(LOW + roundi(float(wanted - LOW) / SAMPLES) * SAMPLES, LOW, TOP_SAMPLE)
		if not _files.has(own):
			_files[own] = Sounds.stream("loop_cathedral_crypt_flute_%d" % own)
		var loud := float(STOPS[i][2])
		var id := _pipes.play_stream(_files[own], randf(), loud + (0.0 if by_itself else _breath()), pow(2.0, (wanted - own) / 12.0), AudioServer.PLAYBACK_TYPE_DEFAULT, Sounds.ROOM_BUS)
		if id != AudioStreamPlaybackPolyphonic.INVALID_ID:
			pipes.append([id, loud])
	_sounding[note] = pipes
	if by_itself or wind > 0.05:
		sound("cathedral_crypt_chiff", KEYS_AT + Vector3(0, 0.5, -0.3), -24.0, clampf(pow(2.0, (note - 66) / 24.0), 0.6, 1.6))


## How loud the wind there is makes a pipe, in decibels.
func _breath() -> float:
	return lerpf(-50.0, 0.0, pow(clampf(wind * 2.2, 0.0, 1.0), 0.4))


func _process(delta: float) -> void:
	_pumped = maxf(_pumped - delta, 0.0)
	if _station.in_use() and Input.is_physical_key_pressed(KEY_SPACE):
		pump()
	_lever.rotation.x = -0.10 + 0.34 * sin(PI * clampf(_pumped / PUMP_SECONDS, 0.0, 1.0))
	wind = maxf(wind - delta * (LEAK + NOTE_LEAK * _down.size()), 0.0)
	_play_echo(delta)
	if _pipes != null:
		for note: int in _sounding:
			if _down.has(note):
				for pipe: Array in _sounding[note]:
					_pipes.set_stream_volume(pipe[0], float(pipe[1]) + _breath())
		for pipe: Array in _dying.duplicate():
			pipe[2] = float(pipe[2]) - delta
			if pipe[2] <= 0.0:
				_pipes.stop_stream(pipe[0])
				_dying.erase(pipe)
			else:
				_pipes.set_stream_volume(pipe[0], float(pipe[1]) - 30.0 * (1.0 - clampf(float(pipe[2]) / 0.09, 0.0, 1.0)))
	var moving := false
	for i: int in _angles.size():
		var to := 0.055 if _down.has(i + LOW) or i + LOW == _echo_note and _seen_stops_it else 0.0
		if not is_equal_approx(_angles[i], to):
			_angles[i] = move_toward(_angles[i], to, delta * 1.1)
			_place(i + LOW)
			moving = true
	if moving or not _sounding.is_empty() or not _dying.is_empty() or not _echo.is_empty() or _pumped > 0.0 or _station.in_use():
		return
	_idle += delta
	if _idle > 1.0:
		_speaker.stop()
		_pipes = null
		set_process(false)


# --- By itself ------------------------------------------------------------------------------------------

func _on_news(what: StringName, about: Dictionary) -> void:
	if what != &"organ_quiet":
		return
	var notes: Array[int] = []
	for each: Variant in about.get("notes", []):
		var note := int(each) if not each is Dictionary and not each is Array else int(each[0]) if each is Array else int((each as Dictionary).get("note", 60))
		while note > HIGH - 5:
			note -= 12
		while note < LOW:
			note += 12
		notes.append(note)
	if notes.is_empty() or _station.in_use():
		return
	play_by_itself(notes.slice(-MOST), 1.2)


## Plays some notes with nobody at the keys. If `shy`, being looked at stops it.
func play_by_itself(notes: Array[int], after: float, shy := true) -> void:
	_stop_echo()
	_echo = notes.duplicate()
	_echo_left = after
	_seen_stops_it = shy
	set_process(true)


func is_playing_by_itself() -> bool:
	return not _echo.is_empty() or _echo_note >= 0


func _play_echo(delta: float) -> void:
	if _echo.is_empty() and _echo_note < 0:
		return
	_echo_left -= delta
	if _echo_left > 0.0:
		return
	if _echo_note >= 0:
		if not _down.has(_echo_note):
			_end(_echo_note, 0.14)
		_echo_note = -1
	if _echo.is_empty():
		return
	if _seen_stops_it and _is_watched():
		_stop_echo()
		return
	_echo_note = _echo.pop_front()
	if not _down.has(_echo_note):
		_sound(_echo_note, true)
	_echo_left = BEAT * (2.2 if _echo.is_empty() else 1.0)


func _stop_echo() -> void:
	_echo.clear()
	if _echo_note >= 0 and not _down.has(_echo_note):
		_end(_echo_note, 0.3)
	_echo_note = -1


func _is_watched() -> bool:
	var here := Cathedral.of(self)
	return here != null and here.is_watched(to_global(KEYS_AT))


## Once a second: whether somebody is in the crypt, not looking, and it has been a while.
func _wait() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or _station.in_use() or is_playing_by_itself():
		return
	if absf(player.global_position.y - global_position.y) > 1.5:
		return
	_alone += 1.0
	if _alone < WAIT or _is_watched() or player.global_position.distance_to(global_position) < 2.5:
		return
	_alone = 0.0
	if not waiting:
		phrase = answered % PHRASES.size()
	waiting = true
	_played.clear()
	_show()
	var notes: Array[int] = []
	notes.assign(PHRASES[phrase][0])
	play_by_itself(notes, 0.2)


## Listens for its own phrase, in any octave.
func _listen(note: int) -> void:
	if not waiting:
		return
	_played.append(note % 12)
	var wanted: Array = PHRASES[phrase][0]
	if _played.size() > wanted.size():
		_played.pop_front()
	if _played.size() < wanted.size():
		return
	for i: int in wanted.size():
		if _played[i] != int(wanted[i]) % 12:
			return
	waiting = false
	answered += 1
	_played.clear()
	_alone = 0.0
	var more: Array[int] = []
	more.assign(PHRASES[phrase][1])
	_seen_stops_it = false
	_answer(more)


## It goes on where the player left off. No key moves.
func _answer(notes: Array[int]) -> void:
	await get_tree().create_timer(1.3, false).timeout
	play_by_itself(notes, 0.1, false)
	Captions.say(self, "It goes on from there. None of the keys move.")
	_show()
	Cathedral.keep(self, "echo")


# --- The keyboard and the mouse --------------------------------------------------------------------------

func _on_pressed(event: InputEvent) -> void:
	set_process(true)
	var key := event as InputEventKey
	if key != null and not key.echo:
		_on_key(key.physical_keycode, key.pressed)
	var click := event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		var stop := _stop_under(click.position) if click.pressed else -1
		if stop >= 0:
			draw_stop(stop, not drawn[stop])
		else:
			_move_mouse(_note_under(click.position) if click.pressed else -1)
	var motion := event as InputEventMouseMotion
	if motion != null and _mouse >= 0:
		var note := _note_under(motion.position)
		if note >= 0:
			_move_mouse(note)


func _on_key(code: Key, pressed: bool) -> void:
	if not pressed:
		if _by_key.has(code):
			release(_by_key[code])
			_by_key.erase(code)
	elif code == KEY_SPACE:
		pump()
	elif code in [KEY_LEFT, KEY_DOWN]:
		bottom = maxi(bottom - 12, LOW)
	elif code in [KEY_RIGHT, KEY_UP]:
		bottom = mini(bottom + 12, 60)
	else:
		var note := -1
		if code in PianoStation.LOWER:
			note = bottom + PianoStation.LOWER.find(code)
		elif code in PianoStation.UPPER:
			note = bottom + 12 + PianoStation.UPPER.find(code)
		if note >= LOW and note <= HIGH:
			if wind < 0.05:
				_station.say_hint("[Space]  Pump the bellows first")
			_by_key[code] = note
			hold(note)


func _move_mouse(note: int) -> void:
	if note == _mouse:
		return
	if _mouse >= 0:
		release(_mouse)
	_mouse = note
	if note >= 0:
		if wind < 0.05:
			_station.say_hint("[Space]  Pump the bellows first")
		hold(note)


func _let_go() -> void:
	for note: int in _by_key.values():
		release(note)
	_by_key.clear()
	_move_mouse(-1)


func _stop_under(at: Vector2) -> int:
	var camera := get_viewport().get_camera_3d()
	for i: int in STOPS.size():
		var middle := to_global(_knobs[i].position)
		var on_screen := camera.unproject_position(middle)
		if on_screen.distance_to(at) < on_screen.distance_to(camera.unproject_position(middle + camera.global_basis.x * 0.035)):
			return i
	return -1


func _note_under(at: Vector2) -> int:
	var camera := get_viewport().get_camera_3d()
	var hit: Variant = Plane(global_basis.y.normalized(), to_global(KEYS_AT)).intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))
	if hit == null:
		return -1
	var point := to_local(hit) - KEYS_AT
	if point.z > 0.01 or point.z < -WHITE.z:
		return -1
	var best := -1
	for i: int in _places.size():
		var black := PianoKeys.is_black(i + LOW)
		var near := absf(point.x - _places[i].x)
		if black and near < BLACK.x / 2.0 + 0.001 and point.z < BLACK.z - WHITE.z:
			return i + LOW
		if not black and near <= PITCH / 2.0:
			best = i + LOW
	return best


func capture() -> Dictionary:
	return {"drawn": drawn, "phrase": phrase, "waiting": waiting, "answered": answered}


func restore(state: Dictionary) -> void:
	var out: Array = state.get("drawn", drawn)
	for i: int in mini(out.size(), drawn.size()):
		drawn[i] = bool(out[i])
	phrase = clampi(int(state.get("phrase", 0)), 0, PHRASES.size() - 1)
	waiting = bool(state.get("waiting", false))
	answered = int(state.get("answered", 0))
	_show()
