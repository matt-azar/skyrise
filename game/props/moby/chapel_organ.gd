class_name MobyChapelOrgan
extends Prop
## The chapel's reed organ, in the gallery. Pump the bellows with Space and play it
## from the keyboard or with the mouse. It also plays the hymn on the board by
## itself, and does the same during the service. The player sits at +Z.

signal played(note: int)

const GROUP := &"moby_chapel_organ"
const LOW := 29 # Five octaves, F to E.
const HIGH := 88
const PITCH := 0.0236 # From one white key to the next.
const WHITE := Vector3(0.0222, 0.018, 0.142)
const BLACK := Vector3(0.0115, 0.018, 0.09)
const KEYS_AT := Vector3(0, 0.735, 0.285) # The front edge of the keyboard's middle.
const SAMPLES := 6 # Semitones between recorded reeds.
const TUNES := "res://data/moby_dick/chapel_tunes.json"
## Name on the knob, recording, semitones up, loudness.
const STOPS: Array[Array] = [
	["Bourdon\n16", "flute", -12, -3.0], ["Diapason\n8", "reed", 0, -7.0], ["Dulciana\n8", "flute", 0, -4.0],
	["Flute\n4", "flute", 12, -8.0], ["Tremulant", "", 0, 0.0],
]
const TREMULANT := 4
const LEAK := 0.035 # Wind lost in a second, and more for every note.
const NOTE_LEAK := 0.022
const PUMP := 0.34
const PUMP_SECONDS := 0.5
const HYMNS: Dictionary[int, String] = {18: "windham", 100: "hundredth"}
const HYMN_NAMES: Dictionary[String, String] = {"windham": "Hymn 18.  Windham.", "hundredth": "Hymn 100.  Old Hundredth."}

static var _tunes: Dictionary = {}

var wind := 0.0 ## In the bellows, from 0 to 1.
var drawn: Array[bool] = [false, true, true, false, false]
var serving := false ## The hymn that is playing belongs to the service.
var bottom := 48 ## The C that Z plays.

var _station: PropStation
var _whites: MultiMesh
var _blacks: MultiMesh
var _places: Array[Vector3] = []
var _angles := PackedFloat32Array()
var _down: Dictionary[int, int] = {} # How many want each key held.
var _by_key: Dictionary[Key, int] = {}
var _mouse := -1
var _knobs: Array[Node3D] = []
var _pedals: Array[Node3D] = []
var _foot := 0
var _pumped := 0.0
var _speaker: AudioStreamPlayer3D
var _reeds: AudioStreamPlaybackPolyphonic
var _reed_files: Dictionary[String, AudioStream] = {}
var _sounding: Dictionary[int, Array] = {} # By note: [stream id, loudness, pitch] for each stop.
var _dying: Array[Array] = [] # [stream id, loudness, seconds left]
var _quiet := 0.0
var _record: AudioStreamPlayer3D
var _playing := "" # The hymn, while it plays itself.
var _next := 0
var _ends: Array[Array] = [] # [time, note]
var _verse := 0
var _hymn_handle: Interactable


static func of(node: Node) -> MobyChapelOrgan:
	return node.get_tree().get_first_node_in_group(GROUP) as MobyChapelOrgan if node.is_inside_tree() else null


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_whites = _keys(WHITE, "#d9cfb6 r0.4", 35 + 1)
	_blacks = _keys(BLACK, "#15110e r0.4", 25)
	_angles.resize(HIGH - LOW + 1)
	var white := 0
	var black := 0
	var wide := 36 * PITCH
	for note: int in range(LOW, HIGH + 1):
		if PianoKeys.is_black(note):
			_places.append(Vector3(-wide / 2.0 + white * PITCH, 0.0105, black))
			black += 1
		else:
			_places.append(Vector3(-wide / 2.0 + (white + 0.5) * PITCH, 0, white))
			white += 1
	_whites.visible_instance_count = white
	_blacks.visible_instance_count = black
	for note: int in range(LOW, HIGH + 1):
		_place(note)
	for i: int in STOPS.size():
		var knob := pivot(_knob_place(i))
		var shaft := cylinder(0.0065, 0.07, Vector3(0, 0, -0.02), "#5a3a22 r0.6", knob)
		shaft.rotation.x = PI / 2.0
		var face := lathe([Vector2(0, 0), Vector2(0.017, 0), Vector2(0.019, 0.008), Vector2(0.013, 0.014), Vector2(0, 0.0155)], Vector3(0, 0, 0.012), "#241812 r0.35", knob)
		face.rotation.x = PI / 2.0
		var plate := cylinder(0.0115, 0.002, Vector3(0, 0, 0.0275), "#cfc4a6 r0.5", knob)
		plate.rotation.x = PI / 2.0
		words(STOPS[i][0], 0.0068 if i != TREMULANT else 0.0052, Vector3(0, 0, 0.029), Color("241812"), "serif_bold", knob).visibility_range_end = 5.0
		for piece: MeshInstance3D in [shaft, face, plate]:
			piece.visibility_range_end = 9.0
		_knobs.append(knob)
	for side: int in 2:
		var pedal := pivot(Vector3((side * 2 - 1) * 0.135, 0.075, 0.05))
		pedal.rotation.x = 0.42
		rounded(Vector3(0.20, 0.018, 0.28), 0.006, Vector3(0, 0.0, 0.14), "moby_beam_loose", pedal)
		rounded(Vector3(0.175, 0.006, 0.24), 0.003, Vector3(0, 0.011, 0.145), "#4a2d28 r1", pedal)
		_pedals.append(pedal)
	_speaker = AudioStreamPlayer3D.new()
	var many := AudioStreamPolyphonic.new()
	many.polyphony = 48
	_speaker.stream = many
	_speaker.bus = Sounds.ROOM_BUS
	_speaker.unit_size = 5.0
	_speaker.max_distance = 26.0
	_speaker.position = Vector3(0, 0.6, 0)
	add_child(_speaker)
	_record = AudioStreamPlayer3D.new()
	_record.bus = Sounds.ROOM_BUS
	_record.unit_size = 9.0
	_record.max_distance = 26.0
	_record.position = Vector3(0, 0.8, -0.6)
	_record.finished.connect(_on_hymn_ended)
	add_child(_record)
	_station = station("Play the organ", "[Space]  Pump      [Z] to [/] and [Q] to [P]  Play      [Left] [Right]  Octave      Click a stop to draw it",
			Vector3(0.9, 0.16, 0.24), KEYS_AT + Vector3(0, 0.02, -0.02), Vector3(0, 1.27, 0.86), Vector3(0, 0.86, -0.05))
	_station.wants_mouse = true
	_station.field_of_view = 62.0
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(_let_go)
	_hymn_handle = handle("Play the hymn on the board", Vector3(0.2, 0.26, 0.1), Vector3(0.115, 1.12, 0.06), func(_player: Player) -> void: _on_hymn_book())
	_show_stops()
	set_process(false)


func _keys(size: Vector3, paint: String, count: int) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Blocks.rounded_mesh(size, 0.0016, paint)
	many.instance_count = count
	many.custom_aabb = AABB(Vector3(-0.45, -0.06, -0.17), Vector3(0.9, 0.1, 0.19))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.position = KEYS_AT
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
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
	return Vector3([-0.33, -0.25, -0.17, 0.25, 0.33][i], 0.835, 0.105)


# --- Playing ---------------------------------------------------------------------------------

func hold(note: int) -> void:
	if note < LOW or note > HIGH:
		return
	_down[note] = _down.get(note, 0) + 1
	set_process(true)
	if _down[note] == 1 and _playing.is_empty():
		_sound(note)
		played.emit(note)


func release(note: int) -> void:
	if not _down.has(note):
		return
	_down[note] -= 1
	set_process(true)
	if _down[note] <= 0:
		_down.erase(note)
		for reed: Array in _sounding.get(note, []):
			_dying.append([reed[0], reed[1], 0.07])
		_sounding.erase(note)


func is_down(note: int) -> bool:
	return _down.has(note)


func is_sounding(note: int) -> bool:
	return _sounding.has(note)


func pump() -> void:
	if _pumped > 0.0:
		return
	_pumped = PUMP_SECONDS
	_foot = 1 - _foot
	wind = minf(wind + PUMP, 1.0)
	sound("moby_chapel_pump", _pedals[_foot].position, -14.0, randf_range(0.94, 1.06))
	set_process(true)


func draw_stop(i: int, out: bool) -> void:
	drawn[i] = out
	sound("moby_chapel_stop", _knob_place(i), -9.0, 1.0 + i * 0.03)
	_show_stops(false)
	# What is being held speaks again with the new stops.
	for note: int in _sounding.keys():
		for reed: Array in _sounding[note]:
			_dying.append([reed[0], reed[1], 0.05])
		_sounding.erase(note)
		_sound(note)


func _show_stops(instant := true) -> void:
	for i: int in STOPS.size():
		var z := _knob_place(i).z + (0.03 if drawn[i] else 0.0)
		if instant:
			_knobs[i].position.z = z
		else:
			create_tween().tween_property(_knobs[i], ^"position:z", z, 0.12)


func _sound(note: int) -> void:
	if _reeds == null or not _speaker.playing:
		_speaker.play()
		_reeds = _speaker.get_stream_playback() as AudioStreamPlaybackPolyphonic
	_quiet = 0.0
	var reeds: Array = []
	for i: int in TREMULANT:
		if not drawn[i]:
			continue
		var wanted := note + int(STOPS[i][2])
		var own := clampi(LOW + roundi(float(wanted - LOW) / SAMPLES) * SAMPLES, LOW, LOW + 60)
		var pitch := pow(2.0, (wanted - own) / 12.0)
		var loud := float(STOPS[i][3])
		var id := _reeds.play_stream(_reed(STOPS[i][1], own), randf(), loud + _breath(), pitch, AudioServer.PLAYBACK_TYPE_DEFAULT, Sounds.ROOM_BUS)
		if id != AudioStreamPlaybackPolyphonic.INVALID_ID:
			reeds.append([id, loud, pitch])
	_sounding[note] = reeds


func _reed(kind: String, note: int) -> AudioStream:
	var id := "loop_moby_chapel_%s_%d" % [kind, note]
	if not _reed_files.has(id):
		_reed_files[id] = Sounds.stream(id)
	return _reed_files[id]


## How loud the wind there is makes a reed, in decibels.
func _breath() -> float:
	return lerpf(-46.0, -5.0, pow(clampf(wind * 1.5, 0.0, 1.0), 0.45))


func _process(delta: float) -> void:
	_pumped = maxf(_pumped - delta, 0.0)
	if _station.in_use() and Input.is_physical_key_pressed(KEY_SPACE):
		pump()
	var itself := not _playing.is_empty()
	if itself:
		_follow()
		if _pumped <= 0.0:
			_pumped = 0.8
			_foot = 1 - _foot
	else:
		wind = maxf(wind - delta * (LEAK + NOTE_LEAK * _sounding.size()), 0.0)
	for side: int in 2:
		var press := sin(PI * clampf(_pumped / (0.8 if itself else PUMP_SECONDS), 0.0, 1.0)) if side == _foot else 0.0
		_pedals[side].rotation.x = 0.42 - 0.30 * press
	_shape_sound(delta)
	var moving := _move_keys(delta)
	if not itself and not moving and _sounding.is_empty() and _dying.is_empty() and _pumped <= 0.0 and not _station.in_use():
		_quiet += delta
		if wind <= 0.0 and _quiet > 1.0:
			_speaker.stop()
			_reeds = null
			set_process(false)


func _shape_sound(delta: float) -> void:
	if _reeds == null:
		return
	var time := Time.get_ticks_msec() / 1000.0
	var shake := sin(time * TAU * 5.4) if drawn[TREMULANT] else 0.0
	var weak := 1.0 - smoothstep(0.0, 0.3, wind)
	for note: int in _sounding:
		for reed: Array in _sounding[note]:
			_reeds.set_stream_volume(reed[0], float(reed[1]) + _breath() + shake * 1.6)
			_reeds.set_stream_pitch_scale(reed[0], float(reed[2]) * (1.0 + shake * 0.004 - weak * 0.035)) # Little wind plays flat.
	for reed: Array in _dying.duplicate():
		reed[2] = float(reed[2]) - delta
		if reed[2] <= 0.0:
			_reeds.stop_stream(reed[0])
			_dying.erase(reed)
		else:
			_reeds.set_stream_volume(reed[0], float(reed[1]) + _breath() - 30.0 * (1.0 - float(reed[2]) / 0.07))


func _move_keys(delta: float) -> bool:
	var moving := false
	for i: int in _angles.size():
		var wanted := 0.055 if _down.has(i + LOW) else 0.0
		if not is_equal_approx(_angles[i], wanted):
			_angles[i] = move_toward(_angles[i], wanted, delta * 1.1)
			_place(i + LOW)
			moving = true
	return moving


# --- The keyboard and the mouse -------------------------------------------------------------------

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
		bottom = maxi(bottom - 12, 24)
	elif code in [KEY_RIGHT, KEY_UP]:
		bottom = mini(bottom + 12, 72)
	else:
		var note := _note_for(code)
		if note >= LOW and note <= HIGH:
			if not _playing.is_empty():
				stop_hymn()
			if wind < 0.03 and _by_key.is_empty():
				_station.say_hint("[Space]  Pump the bellows first")
			_by_key[code] = note
			hold(note)


func _note_for(code: Key) -> int:
	if code in PianoStation.LOWER:
		return bottom + PianoStation.LOWER.find(code)
	return bottom + 12 + PianoStation.UPPER.find(code) if code in PianoStation.UPPER else -1


func _move_mouse(note: int) -> void:
	if note == _mouse:
		return
	if _mouse >= 0:
		release(_mouse)
	_mouse = note
	if note >= 0:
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
		var edge := camera.unproject_position(middle + camera.global_basis.x * 0.026)
		if camera.unproject_position(middle).distance_to(at) < camera.unproject_position(middle).distance_to(edge):
			return i
	return -1


func _note_under(at: Vector2) -> int:
	var camera := get_viewport().get_camera_3d()
	var level := Plane(global_basis.y.normalized(), to_global(KEYS_AT))
	var hit: Variant = level.intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))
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


# --- Hymns ---------------------------------------------------------------------------------------------

static func tunes() -> Dictionary:
	if _tunes.is_empty():
		_tunes = Building.read_json(TUNES)
	return _tunes


func _on_hymn_book() -> void:
	if not _playing.is_empty():
		if serving:
			Captions.say(self, "The organ is playing for the service.")
		else:
			stop_hymn()
		return
	var service := MobyChapelService.of(self)
	if service != null and service.is_on():
		Captions.say(self, "The organ can't be played during the sermon.")
		return
	var board := get_tree().get_first_node_in_group(MobyChapelBoard.GROUP) as MobyChapelBoard
	var number := board.number(0) if board != null else 18
	if HYMNS.has(number):
		play_hymn(HYMNS[number])
	elif number == 0:
		Captions.say(self, "There is no number on the board.")
	else:
		sound("moby_chapel_pump", Vector3(0, 0.3, 0), -8.0, 0.8)
		Captions.say(self, "The organ has no hymn for number %d. It plays 18 and 100." % number)


func play_hymn(id: String, for_service := false) -> void:
	stop_hymn()
	_let_go()
	_playing = id
	serving = for_service
	_next = 0
	_verse = 0
	_ends.clear()
	_record.stream = load(Sounds.FOLDER + "moby_chapel_%s.ogg" % id) as AudioStream
	_record.play()
	_hymn_handle.prompt = "Stop the hymn"
	if _heard():
		Captions.say(self, HYMN_NAMES[id], 3.0)
	set_process(true)


func stop_hymn() -> void:
	if _playing.is_empty():
		return
	_record.stop()
	_end_hymn()


func is_playing() -> bool:
	return not _playing.is_empty()


func _on_hymn_ended() -> void:
	if _playing.is_empty():
		return
	var served := serving
	_end_hymn()
	if served:
		var service := MobyChapelService.of(self)
		if service != null:
			service.hymn_over()


func _end_hymn() -> void:
	_playing = ""
	serving = false
	for end: Array in _ends:
		release(int(end[1]))
	_ends.clear()
	_hymn_handle.prompt = "Play the hymn on the board"


## Moves the keys and shows the words along with the recording.
func _follow() -> void:
	var now := _record.get_playback_position()
	var tune: Dictionary = tunes()[_playing]
	var notes: Array = tune.notes
	for end: Array in _ends.duplicate():
		if float(end[0]) <= now:
			release(int(end[1]))
			_ends.erase(end)
	while _next < notes.size() and float(notes[_next][0]) <= now:
		var note: Array = notes[_next]
		if float(note[0]) + float(note[2]) > now:
			hold(int(note[1]))
			_ends.append([float(note[0]) + float(note[2]), int(note[1])])
		_next += 1
	var starts: Array = tune.lines
	while _verse < starts.size() and float(starts[_verse][0]) <= now + 0.1:
		if _playing == "windham" and _heard():
			var words_here: Array = MobyChapelService.service().hymn[int(starts[_verse][1])]
			Captions.say(self, str(words_here[int(starts[_verse][2])]), 8.0)
		_verse += 1


func _heard() -> bool:
	var service := MobyChapelService.of(self)
	return service != null and service.is_visited()


func capture() -> Variant:
	return drawn


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), drawn.size()):
		drawn[i] = bool((state as Array)[i])
	_show_stops()
