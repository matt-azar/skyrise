class_name HauntedSleepPhonograph
extends HauntedSleep
## A cylinder phonograph with nothing on its label. It plays the last minute of
## this room: your steps, the drawer, the chair. While the player is here it
## really does record what the room's things sound like.

const LONGEST := 40.0
const PLAYS := 15.0
const HORN := Vector3(0.1, 0.62, 0.3)

var _taker: AudioEffectRecord
var _taken: AudioStreamWAV
var _heard := 0.0
var _speaker: AudioStreamPlayer3D
var _hiss: AudioStreamPlayer3D
var _voice: Voice
var _drum: Node3D
var _handle: Interactable
var _playing := 0.0
var _plays := 0


func _ready() -> void:
	_build()
	_speaker = AudioStreamPlayer3D.new()
	_speaker.position = HORN
	_speaker.unit_size = 5.0
	_speaker.max_distance = 14.0
	_speaker.volume_db = 5.0
	add_child(_speaker) # Not on the room's bus, or it would record itself.
	_hiss = loop("loop_haunted_sleep_cylinder", HORN, -12.0, 10.0)
	_voice = Voice.add_to(self, HORN)
	_handle = handle("Play the cylinder", Vector3(0.5, 0.42, 0.42), Vector3(0, 0.24, 0), func(_player: Player) -> void:
		if _playing > 0.0:
			stop()
		else:
			play())
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_listen)
	add_child(timer)
	set_process(false)


func play() -> void:
	_keep()
	_playing = PLAYS
	_handle.prompt = "Lift the needle"
	sound(A + "crackle", HORN, -8.0)
	_hiss.play()
	if _taken != null and _taken.data.size() > 0:
		_speaker.stream = _taken
		_speaker.pitch_scale = 0.93
		var long := _taken.get_length()
		_speaker.play(maxf(0.0, long - PLAYS - 4.0))
	else:
		sound(A + "step", HORN, -8.0)
	Captions.say(self, "Footsteps. A door. A pause. It is this room, a minute ago." if _plays == 0 else "This room, a minute ago. You sound very sure of yourself.", 5.0)
	_plays += 1
	set_process(true)


func stop() -> void:
	_playing = 0.0
	set_process(false)
	_speaker.stop()
	_hiss.stop()
	_voice.quiet()
	_handle.prompt = "Play the cylinder"
	sound("click", HORN, -14.0)


func _process(delta: float) -> void:
	_drum.rotate_x(delta * 5.0)
	var before := _playing
	_playing -= delta
	if before > 5.5 and _playing <= 5.5: # The part you don't remember.
		if is_restless():
			_voice.speak(VOICES + "still_you")
		else:
			sound(A + "sigh", HORN, -12.0)
			Captions.say(self, "And then somebody else, breathing out.")
	if _playing <= 0.0:
		stop()


## Once a second: starts a fresh recording when the player comes in, or when
## the last has gone on long enough.
func _listen() -> void:
	var is_here := house() != null and house().player_place() == house().place_of(global_position)
	if not is_here or _playing > 0.0:
		if _taker != null and _taker.is_recording_active():
			_keep()
		return
	if _taker == null:
		Sounds.set_up()
		_taker = AudioEffectRecord.new()
		AudioServer.add_bus_effect(AudioServer.get_bus_index(Sounds.ROOM_BUS), _taker)
	if not _taker.is_recording_active():
		_heard = 0.0
		_taker.set_recording_active(true)
	_heard += 1.0
	if _heard > LONGEST:
		_keep()


func _keep() -> void:
	if _taker == null or not _taker.is_recording_active():
		return
	_taker.set_recording_active(false)
	if _heard > 6.0 or _taken == null:
		_taken = _taker.get_recording()


func _exit_tree() -> void:
	if _taker == null:
		return
	_taker.set_recording_active(false)
	var bus := AudioServer.get_bus_index(Sounds.ROOM_BUS)
	for i: int in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
		if AudioServer.get_bus_effect(bus, i) == _taker:
			AudioServer.remove_bus_effect(bus, i)
	_taker = null


func _build() -> void:
	var still := pivot(Vector3.ZERO)
	rounded(Vector3(0.44, 0.03, 0.28), 0.008, Vector3(0, 0.015, 0), "haunted_wood", still)
	rounded(Vector3(0.4, 0.12, 0.24), 0.012, Vector3(0, 0.09, 0), "haunted_wood", still)
	rounded(Vector3(0.42, 0.02, 0.26), 0.008, Vector3(0, 0.16, 0), "haunted_wood", still)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.02, 0.09, 0.05), 0.006, Vector3(side * 0.13, 0.215, 0), "haunted_iron", still)
	tube([Vector3(-0.15, 0.27, -0.03), Vector3(0.15, 0.27, -0.03)] as Array[Vector3], 0.005, "haunted_brass", still)
	tube([Vector3(0.2, 0.09, 0), Vector3(0.25, 0.09, 0), Vector3(0.25, 0.03, 0.03), Vector3(0.28, 0.03, 0.03)] as Array[Vector3], 0.006, "haunted_iron", still)
	# The horn: a morning glory, tipped up and out over the front.
	var horn := pivot(Vector3(0.02, 0.29, 0.0), still)
	horn.rotation = Vector3(0.95, 0.35, 0)
	lathe([Vector2(0.012, 0), Vector2(0.018, 0.12), Vector2(0.034, 0.26), Vector2(0.075, 0.38), Vector2(0.15, 0.46), Vector2(0.185, 0.475), Vector2(0.148, 0.452), Vector2(0.072, 0.372), Vector2(0.03, 0.255), Vector2(0.014, 0.12)] as Array[Vector2], Vector3.ZERO, "haunted_brass", horn)
	tube([Vector3(0.02, 0.22, 0.05), Vector3(0.02, 0.26, 0.04), Vector3(0.02, 0.29, 0.0)] as Array[Vector3], 0.011, "haunted_brass", still)
	fuse(still)
	_drum = pivot(Vector3(0, 0.215, 0))
	var wax := cylinder(0.034, 0.19, Vector3.ZERO, "#3a2c20 r0.35", _drum)
	wax.rotation.z = PI / 2.0
	box(Vector3(0.012, 0.004, 0.07), Vector3(0.09, 0, 0), "#d8c8a0 r0.9", _drum)
