class_name CathedralBellsCarillon
extends Prop
## A carillon of 25 bells, two octaves up from middle C's octave, played with the fists on
## oak batons. The player stands at +Z. The keyboard's rows and the mouse both play it.
## Tunes light the next baton and wait for it.

const LOW := 72
const HIGH := 96
const FOLDER := "res://art/models/cathedral_bells/"
const TUNES := "res://data/cathedral/bells_tunes.json"
const HINGE_Z := 0.02
const NATURAL_Y := 0.98
const SHARP_Y := 1.12
const PITCH := 0.064
const DOWN := 0.13 # Radians a baton goes down
const RACK := 2.72 # Height of the lowest beam the bells hang from
const STEPS_BETWEEN := 3 # Semitones between recordings

var tune := ""
var chosen := 0 ## On the card of tunes
var next := 0 ## In the tune
var is_listening := false ## The batons play it by themselves
var played: Array = [] ## Tunes the player has finished

var _tunes: Dictionary = {}
var _station: PropStation
var _batons: Array[MeshInstance3D] = []
var _press := PackedFloat32Array()
var _clappers: MultiMesh
var _kicks := PackedFloat32Array()
var _hung: Array[Transform3D] = []
var _held: Dictionary[int, bool] = {}
var _mouse := -1
var _speaker: AudioStreamPlayer3D
var _bells: AudioStreamPlaybackPolyphonic
var _wait := 0.0
var _free := 0
var _marker: MeshInstance3D
var _card: Label3D
var _lit := StandardMaterial3D.new()


func _ready() -> void:
	remember()
	_tunes = Building.read_json(TUNES)
	_press.resize(HIGH - LOW + 1)
	_kicks.resize(HIGH - LOW + 1)
	var scene := (load(FOLDER + "carillon.glb") as PackedScene).instantiate()
	var baton := (scene.get_node(^"baton") as MeshInstance3D).mesh
	for note: int in range(LOW, HIGH + 1):
		_batons.append(part(baton, _place(note)))
		_batons[-1].visibility_range_end = 16.0
	_hang((scene.get_node(^"bell") as MeshInstance3D).mesh, (scene.get_node(^"clapper") as MeshInstance3D).mesh)
	scene.free()
	_lit.albedo_color = Color("3f6fe0")
	_lit.emission_enabled = true
	_lit.emission = Color("3f6fe0")
	_lit.emission_energy_multiplier = 1.6
	var ring := TorusMesh.new()
	ring.inner_radius = 0.018
	ring.outer_radius = 0.027
	ring.rings = 20
	ring.ring_segments = 8
	ring.material = _lit
	_marker = part(ring, Vector3.ZERO)
	_marker.rotation.x = PI / 2.0
	_marker.hide()
	_speaker = AudioStreamPlayer3D.new()
	var many := AudioStreamPolyphonic.new()
	many.polyphony = 24
	_speaker.stream = many
	_speaker.bus = Sounds.ROOM_BUS
	_speaker.unit_size = 7.0
	_speaker.max_distance = 45.0
	_speaker.position = Vector3(0, 3.4, -0.3)
	add_child(_speaker)
	_card = words("", 0.034, Vector3(0, 1.54, -0.068), Color("2a241c"), "serif")
	_card.width = 1100.0
	_card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card.rotation.x = deg_to_rad(-11.0)
	_card.visibility_range_end = 7.0
	_station = station("Play the carillon", "", Vector3(1.05, 0.5, 0.42), Vector3(0, 1.06, 0.24), Vector3(0, 1.72, 1.02), Vector3(0, 1.2, 0.0))
	_station.wants_mouse = true
	_station.field_of_view = 64.0
	_station.began.connect(_on_began)
	_station.finished.connect(_on_finished)
	_station.pressed.connect(_on_pressed)
	_show_card()
	set_process(false)


func _hang(bell: Mesh, clapper: Mesh) -> void:
	# Three beams, the largest bells lowest.
	var rows: Array[Array] = [range(72, 80), range(80, 88), range(88, 97)]
	for r: int in rows.size():
		var widths: Array[float] = []
		var total := 0.0
		for note: int in rows[r]:
			widths.append(_mouth(note) + 0.07)
			total += widths[-1]
		var x := -total / 2.0
		for k: int in widths.size():
			_hung.append(Transform3D(Basis.from_scale(Vector3.ONE * (widths[k] - 0.07)), Vector3(x + widths[k] / 2.0, _beam(r), -0.55 + 0.28 * r)))
			x += widths[k]
	var still := _many(bell)
	_clappers = _many(clapper)
	for i: int in _hung.size():
		still.set_instance_transform(i, _hung[i])
		_clappers.set_instance_transform(i, _hung[i])


static func _beam(r: int) -> float:
	return [3.44, 4.1, 4.62][r] as float


static func _mouth(note: int) -> float:
	return 0.70 * pow(2.0, -(note - LOW) / 12.0 * 0.86)


func _many(mesh: Mesh) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = _hung.size()
	many.custom_aabb = AABB(Vector3(-2.8, 2.6, -1.1), Vector3(5.6, 2.2, 1.5))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.visibility_range_end = 20.0
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	return many


## The hinge of a note's baton.
static func _place(note: int) -> Vector3:
	var octave := (note - LOW) / 12
	var step: float = [0.0, 0.5, 1.0, 1.5, 2.0, 3.0, 3.5, 4.0, 4.5, 5.0, 5.5, 6.0][note % 12]
	return Vector3((octave * 7 + step - 7.0) * PITCH, SHARP_Y if PianoKeys.is_black(note) else NATURAL_Y, HINGE_Z - (0.03 if PianoKeys.is_black(note) else 0.0))


# --- Playing

func strike(note: int, by_hand := true) -> void:
	if note < LOW or note > HIGH:
		return
	if _bells == null or not _speaker.playing:
		_speaker.play()
		_bells = _speaker.get_stream_playback() as AudioStreamPlaybackPolyphonic
	var own := LOW + roundi(float(note - LOW) / STEPS_BETWEEN) * STEPS_BETWEEN
	_bells.play_stream(Sounds.stream("cathedral_bells_small_%d" % own), 0.0, -3.0, pow(2.0, (note - own) / 12.0), AudioServer.PLAYBACK_TYPE_DEFAULT, Sounds.ROOM_BUS)
	sound("cathedral_bells_baton", _place(note), -17.0, randf_range(0.95, 1.05))
	_press[note - LOW] = 1.0
	_kicks[note - LOW] = 1.0
	set_process(true)
	if not by_hand:
		return
	_free += 1
	if not tune.is_empty() and not is_listening:
		_check(note)
	elif _free == 30:
		Cathedral.keep(self, "carillon")


func _check(note: int) -> void:
	var notes: Array = _tunes[tune].notes
	if note != int(notes[next][0]):
		return
	next += 1
	if next >= notes.size():
		_finish_tune()
	_mark()


func _finish_tune() -> void:
	var title := String(_tunes[tune].title)
	if not is_listening:
		if not played.has(tune):
			played.append(tune)
		Captions.say(self, "%s, for whoever was listening." % title, 4.0)
		get_tree().create_timer(3.0, false).timeout.connect(func() -> void: Cathedral.keep(self, "carillon"))
	tune = ""
	next = 0
	is_listening = false
	_show_card()
	_offer()


func choose(id: String, listen := false) -> void:
	tune = id
	next = 0
	is_listening = listen
	_wait = 0.8
	_show_card()
	_mark()
	_offer()
	set_process(true)


func stop_tune() -> void:
	tune = ""
	is_listening = false
	_show_card()
	_mark()
	_offer()


func _mark() -> void:
	var on := not tune.is_empty() and _station.in_use()
	_marker.visible = on
	if on:
		var note := int((_tunes[tune].notes as Array)[next][0])
		_marker.position = _place(note) + Vector3(0, 0, 0.365)


func _process(delta: float) -> void:
	var busy := is_listening
	if is_listening:
		_wait -= delta
		if _wait <= 0.0:
			var notes: Array = _tunes[tune].notes
			var beat := 60.0 / float(_tunes[tune].tempo)
			strike(int(notes[next][0]), false)
			_wait += float(notes[next][1]) * beat
			next += 1
			if next >= notes.size():
				_finish_tune()
			_mark()
	for i: int in _press.size():
		if _held.has(i + LOW):
			_press[i] = 1.0
		elif _press[i] > 0.0:
			_press[i] = maxf(_press[i] - delta * 5.0, 0.0)
		_batons[i].rotation.x = DOWN * _press[i]
		if _kicks[i] > 0.0:
			_kicks[i] = maxf(_kicks[i] - delta * 1.6, 0.0)
			var way := sin(_kicks[i] * 14.0) * _kicks[i] * 0.42
			_clappers.set_instance_transform(i, _hung[i] * Transform3D(Basis(Vector3.RIGHT, way), Vector3.ZERO))
		busy = busy or _press[i] > 0.0 or _kicks[i] > 0.0
	if not busy:
		set_process(false)


# --- Keys, the mouse and the tunes

func _on_began() -> void:
	_mark()
	_offer()


func _on_finished() -> void:
	_held.clear()
	_mouse = -1
	_marker.hide()
	Captions.offer(self, [])


func _offer() -> void:
	if not _station.in_use():
		return
	_station.say_hint("[Z] to [/] and [Q] to [I]  Play      [Up] [Down]  Choose a tune      [Enter]  Learn it      [Tab]  %s" % ("Stop it" if not tune.is_empty() else "Hear it"))


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and not key.echo:
		_on_key(key.physical_keycode, key.pressed)
	var click := event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		_move_mouse(under(click.position) if click.pressed else -1)
	var motion := event as InputEventMouseMotion
	if motion != null and _mouse >= 0:
		var note := under(motion.position)
		if note >= 0:
			_move_mouse(note)


func _on_key(code: Key, pressed: bool) -> void:
	var note := _note_for(code)
	if note >= LOW and note <= HIGH:
		_hold(note, pressed)
	elif pressed and code in [KEY_UP, KEY_DOWN]:
		if tune.is_empty():
			chosen = posmod(chosen + (1 if code == KEY_DOWN else -1), _tunes.size())
			_show_card()
	elif pressed and code in [KEY_ENTER, KEY_KP_ENTER]:
		choose(_tunes.keys()[chosen])
	elif pressed and code == KEY_TAB:
		if tune.is_empty():
			choose(_tunes.keys()[chosen], true)
		else:
			stop_tune()


static func _note_for(code: Key) -> int:
	if code in PianoStation.LOWER:
		return LOW + PianoStation.LOWER.find(code)
	return LOW + 12 + PianoStation.UPPER.find(code) if code in PianoStation.UPPER else -1


func _hold(note: int, down: bool) -> void:
	if down:
		_held[note] = true
		strike(note)
	else:
		_held.erase(note)


func _move_mouse(note: int) -> void:
	if note == _mouse:
		return
	if _mouse >= 0:
		_hold(_mouse, false)
	_mouse = note
	if note >= 0:
		_hold(note, true)


## The note whose baton is under a point on the screen, or -1.
func under(at: Vector2) -> int:
	var camera := get_viewport().get_camera_3d()
	var best := -1
	var least := INF
	for note: int in range(LOW, HIGH + 1):
		var from := camera.unproject_position(to_global(_place(note) + Vector3(0, 0, 0.18)))
		var to := camera.unproject_position(to_global(_place(note) + Vector3(0, 0, 0.42)))
		var side := camera.unproject_position(to_global(_place(note) + Vector3(0.03, 0, 0.42)))
		var gap := at.distance_to(Geometry2D.get_closest_point_to_segment(at, from, to))
		if gap < to.distance_to(side) and gap < least:
			least = gap
			best = note
	return best


func _show_card() -> void:
	if not tune.is_empty():
		_card.text = "%s\n%s" % [_tunes[tune].title, _tunes[tune].by]
		return
	var lines := PackedStringArray()
	for i: int in _tunes.size():
		lines.append(("\u203a  %s  \u2039" if i == chosen else "%s") % (_tunes.values()[i] as Dictionary).title)
	_card.text = "\n".join(lines)


func capture() -> Variant:
	return played


func restore(state: Variant) -> void:
	played = (state as Array).duplicate()
