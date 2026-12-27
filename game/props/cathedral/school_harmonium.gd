class_name CathedralSchoolHarmonium
extends Prop
## A reed organ for the choristers in the stair hall. It is played from the keyboard or with
## the mouse, and it plays a hymn by itself.
##
## tools/cathedral/school_sculpt.py makes everything but the keys. The wall is at z = 0.

const LOW := 29 # Five octaves, F to E.
const HIGH := 88
const PITCH := 0.0236 # From one white key to the next.
const WHITE := Vector3(0.0222, 0.018, 0.142)
const BLACK := Vector3(0.0115, 0.018, 0.09)
const KEYS_AT := Vector3(0, 0.735, 0.42) # The front edge of the keyboard's middle.
const REEDS := "loop_moby_chapel_reed_%d"
const TUNES := "res://data/moby_dick/chapel_tunes.json"
const HYMN := "hundredth"
const HINT := "[Z] to [/] and [Q] to [P]  Play      [Left] [Right]  Octave      [Esc]  Step away"
const PLAY := "Play Hymn 100"

var bottom := 48 ## The C that Z plays.
var is_playing := false

var _notes: CathedralSchoolNotes
var _recordings: Dictionary = {}
var _station: PropStation
var _whites: MultiMesh
var _blacks: MultiMesh
var _places: Array[Vector3] = [] # By note: where it is across, how high, and its place in its mesh.
var _angles := PackedFloat32Array()
var _down: Dictionary[int, int] = {} # By note: the id of its sound.
var _by_key: Dictionary[Key, int] = {}
var _mouse := -1
var _treadles: Array[Node3D] = []
var _time := 0.0
var _hymn: Array = []
var _next := 0
var _clock := 0.0
var _ends: Array[Array] = [] # [second, note]
var _hymn_handle: Interactable


func _ready() -> void:
	for note: int in range(LOW, HIGH + 2, 6):
		_recordings[note] = REEDS % note
	_notes = CathedralSchoolNotes.new()
	_notes.position = Vector3(0, 0.6, 0.2)
	_notes.volume_db = -9.0
	add_child(_notes)
	_whites = _keys(WHITE, "#d9cfb6 r0.4", 35)
	_blacks = _keys(BLACK, "#15110e r0.4", 25)
	_angles.resize(HIGH - LOW + 1)
	var white := 0
	var black := 0
	for note: int in range(LOW, HIGH + 1):
		if PianoKeys.is_black(note):
			_places.append(Vector3((white - 18) * PITCH, 0.0105, black))
			black += 1
		else:
			_places.append(Vector3((white - 17.5) * PITCH, 0, white))
			white += 1
	_whites.visible_instance_count = white
	_blacks.visible_instance_count = black
	for note: int in range(LOW, HIGH + 1):
		_place(note)
	for side: float in [-1.0, 1.0]:
		var treadle := pivot(Vector3(side * 0.232, 0.205, 0.10))
		treadle.rotation.x = 0.5
		part(CathedralSchoolKit.carved("harmonium", "treadle"), Vector3.ZERO, treadle)
		_treadles.append(treadle)
	_station = station("Play the harmonium", HINT, Vector3(0.9, 0.2, 0.22), KEYS_AT + Vector3(0, 0.02, -0.04), Vector3(0, 1.30, 1.02), Vector3(0, 0.88, 0.16))
	_station.wants_mouse = true
	_station.field_of_view = 62.0
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(_let_go)
	_hymn_handle = handle(PLAY, Vector3(0.54, 0.3, 0.1), Vector3(0, 1.17, 0.22), func(_player: Player) -> void:
		if is_playing:
			stop_hymn()
		else:
			play_hymn())
	set_process(false)


func _keys(size: Vector3, paint: String, count: int) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Blocks.rounded_mesh(size, 0.0016, paint)
	many.instance_count = count
	many.custom_aabb = AABB(Vector3(-0.45, -0.06, -0.2), Vector3(0.9, 0.1, 0.22))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.position = KEYS_AT
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	return many


func _place(note: int) -> void:
	var place := _places[note - LOW]
	var is_black := PianoKeys.is_black(note)
	var size := BLACK if is_black else WHITE
	var turn := Basis(Vector3.RIGHT, _angles[note - LOW])
	var hinge := Vector3(place.x, place.y - size.y / 2.0, -WHITE.z - 0.05)
	(_blacks if is_black else _whites).set_instance_transform(int(place.z), Transform3D(turn, hinge + turn * Vector3(0, 0, 0.05 + size.z / 2.0)))


func hold(note: int) -> void:
	if note < LOW or note > HIGH or _down.has(note):
		return
	_down[note] = _notes.play(_recordings, note)
	set_process(true)


func release(note: int) -> void:
	if _down.has(note):
		_notes.stop(_down[note])
		_down.erase(note)


func sounding() -> int:
	return _down.size()


func play_hymn() -> void:
	_let_go()
	if _hymn.is_empty():
		_hymn = ((Building.read_json(TUNES) as Dictionary)[HYMN] as Dictionary).notes
	is_playing = true
	_next = 0
	_clock = 0.0
	_hymn_handle.prompt = "Stop the hymn"
	Captions.say(self, String(CathedralSchoolKit.words().harmonium), 4.0)
	set_process(true)


func stop_hymn() -> void:
	is_playing = false
	_ends.clear()
	for note: int in _down.keys():
		release(note)
	_hymn_handle.prompt = PLAY


func _follow(delta: float) -> void:
	_clock += delta
	for end: Array in _ends.duplicate():
		if float(end[0]) <= _clock:
			release(int(end[1]))
			_ends.erase(end)
	while _next < _hymn.size() and float(_hymn[_next][0]) <= _clock:
		var note: Array = _hymn[_next]
		hold(int(note[1]))
		_ends.append([float(note[0]) + float(note[2]), int(note[1])])
		_next += 1
	if _next >= _hymn.size() and _ends.is_empty():
		stop_hymn()


func _process(delta: float) -> void:
	if is_playing:
		_follow(delta)
	_time += delta
	var is_blown := is_playing or not _down.is_empty()
	for side: int in 2:
		var to := 0.5 - (0.13 + 0.13 * sin(_time * 4.2 + PI * side) if is_blown else 0.0)
		_treadles[side].rotation.x = move_toward(_treadles[side].rotation.x, to, delta * 1.4)
	var is_moving := false
	for i: int in _angles.size():
		var wanted := 0.055 if _down.has(i + LOW) else 0.0
		if not is_equal_approx(_angles[i], wanted):
			_angles[i] = move_toward(_angles[i], wanted, delta * 1.1)
			_place(i + LOW)
			is_moving = true
	if not is_blown and not is_moving and is_equal_approx(_treadles[0].rotation.x, 0.5) and is_equal_approx(_treadles[1].rotation.x, 0.5):
		set_process(false)


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and not key.echo:
		_on_key(key.physical_keycode, key.pressed)
	var click := event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		_move_mouse(_note_under(click.position) if click.pressed else -1)
	var motion := event as InputEventMouseMotion
	if motion != null and _mouse >= 0:
		var note := _note_under(motion.position)
		if note >= 0:
			_move_mouse(note)


func _on_key(code: Key, is_pressed: bool) -> void:
	if not is_pressed:
		if _by_key.has(code):
			release(_by_key[code])
			_by_key.erase(code)
	elif code in [KEY_LEFT, KEY_DOWN]:
		bottom = maxi(bottom - 12, 24)
	elif code in [KEY_RIGHT, KEY_UP]:
		bottom = mini(bottom + 12, 72)
	else:
		var note := _note_for(code)
		if note >= LOW and note <= HIGH:
			if is_playing:
				stop_hymn()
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
		if is_playing:
			stop_hymn()
		hold(note)


func _let_go() -> void:
	for note: int in _by_key.values():
		release(note)
	_by_key.clear()
	_move_mouse(-1)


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
		var away := absf(point.x - _places[i].x)
		if PianoKeys.is_black(i + LOW):
			if away < BLACK.x / 2.0 + 0.001 and point.z < BLACK.z - WHITE.z:
				return i + LOW
		elif away <= PITCH / 2.0:
			best = i + LOW
	return best


func _exit_tree() -> void:
	_down.clear()
	is_playing = false
	set_process(false)
