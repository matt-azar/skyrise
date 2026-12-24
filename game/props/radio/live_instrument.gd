class_name LiveInstrument
extends Prop
## What the quartet's instruments share: recordings that answer at once, keys
## and mouse while played, and the tape loop deck that listens to all of them.
##
## The player's side is +Z. A subclass overrides `play`, which sounds and moves
## the instrument for the player (`layer` -1) or for a layer of the tape.

const BAND := &"live_band"
const DECK := &"live_loop_deck"
const LISTENERS := &"live_listener"

var part_name := ""
var played: PropStation

var _pool: Array[AudioStreamPlayer3D] = []
var _fading: Array[Tween] = []
var _next := 0
var _streams: Dictionary[String, AudioStream] = {}


## Call first in `_ready`, with how many notes can ring together.
func set_up(new_name: String, voices: int, at: Vector3) -> void:
	part_name = new_name
	add_to_group(BAND)
	Sounds.set_up()
	for i: int in voices:
		_pool.append(new_speaker(at))
		_fading.append(null)


func new_speaker(at: Vector3) -> AudioStreamPlayer3D:
	var speaker := AudioStreamPlayer3D.new()
	speaker.bus = Sounds.ROOM_BUS
	speaker.unit_size = 5.0
	speaker.max_distance = 30.0
	speaker.attenuation_filter_cutoff_hz = 20500.0 # Close by, nothing is dulled.
	speaker.position = at
	add_child(speaker)
	return speaker


## Loads recordings ahead, so the first note is not late.
func load_sounds(ids: Array[String]) -> void:
	for id: String in ids:
		_streams[id] = Sounds.stream(id)


## Where the player stands to play. Every instrument can start the tape.
func instrument(prompt: String, size: Vector3, at: Vector3, eye: Vector3, focus: Vector3) -> void:
	played = station(prompt, "", size, at, eye, focus)
	played.wants_mouse = true
	played.began.connect(_begin)
	played.finished.connect(_finish)
	played.pressed.connect(func(event: InputEvent) -> void:
		if key(event) == KEY_TAB:
			var deck := tape()
			if deck != null:
				deck.tap()
		else:
			_played(event))


func tape() -> LiveLoopDeck:
	return get_tree().get_first_node_in_group(DECK) as LiveLoopDeck if is_inside_tree() else null


## Sounds a note from the player's hands and lets the tape hear it.
func perform(data: Array) -> void:
	play(data, -1)
	var deck := tape()
	if deck != null:
		deck.hear(part_name, data)


## Overridden: sounds and shows one note.
func play(_data: Array, _layer: int) -> void:
	pass


## Overridden: the tape stopped or went round.
func hush(_layer: int) -> void:
	pass


## Overridden: a note's pitch as a MIDI number, or -1.
func pitch_of(_data: Array) -> float:
	return -1.0


func _begin() -> void:
	var deck := tape()
	if deck != null and not deck.changed.is_connected(describe):
		deck.changed.connect(describe)
	describe()


func _finish() -> void:
	pass


## Overridden: a key or the mouse, while played.
func _played(_event: InputEvent) -> void:
	pass


## Overridden: the keys to show.
func _keys() -> String:
	return ""


func describe() -> void:
	if not played.in_use():
		return
	var deck := tape()
	played.say_hint(_keys() + ("" if deck == null else "   [Tab]  " + deck.next_step()))


## Starts a recording on the next free voice and says which.
func sing(id: String, volume_db: float, pitch := 1.0) -> int:
	var voice := _next
	for i: int in _pool.size(): # A silent one if there is one, else the oldest.
		var other := (_next + i) % _pool.size()
		if not _pool[other].playing:
			voice = other
			break
	_next = (voice + 1) % _pool.size()
	sing_on(voice, id, volume_db, pitch)
	return voice


func sing_on(voice: int, id: String, volume_db: float, pitch := 1.0) -> void:
	if _fading[voice] != null:
		_fading[voice].kill()
	var speaker := _pool[voice]
	speaker.bus = room_bus()
	speaker.stream = _streams[id]
	speaker.volume_db = volume_db
	speaker.pitch_scale = pitch
	speaker.play()


## Lets a note die away, like a hand laid on it.
func damp(voice: int, seconds := 0.2) -> void:
	if not _pool[voice].playing:
		return
	if _fading[voice] != null:
		_fading[voice].kill()
	_fading[voice] = create_tween()
	_fading[voice].tween_property(_pool[voice], "volume_db", -50.0, seconds)
	_fading[voice].tween_callback(_pool[voice].stop)


## With the microphones open, the room goes out over the air.
func room_bus() -> StringName:
	var air := RadioAir.on(self)
	return RadioAir.bus_of(RadioAir.Channel.MIC) if air != null and air.is_open(RadioAir.Channel.MIC) else Sounds.ROOM_BUS


## The key just pressed, or 0.
static func key(event: InputEvent) -> int:
	var pressed_key := event as InputEventKey
	return pressed_key.physical_keycode if pressed_key != null and pressed_key.pressed and not pressed_key.echo else 0


## The key just let go, or 0.
static func key_up(event: InputEvent) -> int:
	var let_go := event as InputEventKey
	return let_go.physical_keycode if let_go != null and not let_go.pressed else 0


static func clicked(event: InputEvent) -> bool:
	var button := event as InputEventMouseButton
	return button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT


static func unclicked(event: InputEvent) -> bool:
	var button := event as InputEventMouseButton
	return button != null and not button.pressed and button.button_index == MOUSE_BUTTON_LEFT


## Where the mouse meets a plane given in the prop's space, or INF.
func under_mouse(event: InputEventMouse, plane: Plane) -> Vector3:
	var camera := get_viewport().get_camera_3d()
	var from := to_local(camera.project_ray_origin(event.position))
	var way := global_basis.inverse() * camera.project_ray_normal(event.position)
	var hit: Variant = plane.intersects_ray(from, way)
	return hit if hit != null else Vector3.INF


static func hertz(note: float) -> float:
	return 440.0 * pow(2.0, (note - 69.0) / 12.0)


static func note_name(note: float) -> String:
	var nearest := roundi(note)
	return ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"][posmod(nearest, 12)] + str(floori(nearest / 12.0) - 1)
