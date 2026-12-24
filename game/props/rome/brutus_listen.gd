extends Prop
## The street door, from inside. With an ear to its shut leaf the player turns toward one
## sound and another, and looks for the one Portia hears: "a bustling rumour, like a fray".
## The origin is on the ground at the door, and +Z points into the house.

const REACH := 62.0 # Degrees to either side.
const TURN := 42.0
const NARROW := 17.0 # How far from a sound it fades away.
const RUMOUR := 0
const SOUNDS: Array[String] = ["loop_rome_brutus_rumour", "loop_rome_brutus_cart", "loop_rome_brutus_doves", "loop_rome_brutus_smith", "loop_rome_brutus_broom"]
const NAMES: Array[String] = ["(Something. The wind, or a great many people.)", "(A cart, going down the hill.)", "(Doves, under the roof.)", "(A smith, early at work.)", "(Somebody sweeping a step.)"]
const WRONG: Array[String] = ["", "A cart. Lucius hears that one too.", "Doves. There is no news in doves.", "A smith. He is making something with a point.", "Somebody sweeping, for the procession."]
## Where each sound comes from in the three hearings, in degrees to the right.
const PLACES: Array[Array] = [[22, -48, -14, 54, -31], [-40, 47, 8, -12, 29], [36, -52, -26, 12, -4]]
const LOUD: Array[float] = [-3.0, -8.0, -13.0] # The rumour, fainter each time.

var station_: PropStation
var times := 0
var hearing := 0
var facing := 0.0

var _speakers: Array[AudioStreamPlayer3D] = []
var _voice: Voice
var _speed := 0.0
var _named := -1
var _still := 0.0
var _is_busy := false


func _ready() -> void:
	station_ = station("Listen at the door", "[A] [D]  Turn your head      [Space]  That is the wind from the Capitol      [Esc]  Step back", Vector3(0.6, 0.7, 0.2), Vector3(0, 1.5, 0.12), Vector3(0, 1.56, 0.42), Vector3(0, 1.56, -1))
	station_.pressed.connect(_pressed)
	station_.began.connect(_start)
	station_.finished.connect(_stop)
	station_.field_of_view = 58.0
	for i: int in SOUNDS.size():
		_speakers.append(loop(SOUNDS[i], Vector3.ZERO, -60.0, 20.0))
	_voice = Voice.add_to(self, Vector3(-0.5, 1.5, 0.6), -4.0)
	remember()
	set_process(false)


func capture() -> Dictionary:
	return {"times": times}


func restore(state: Dictionary) -> void:
	times = int(state.get("times", 0))


func place_of(sound_: int) -> float:
	return float(PLACES[mini(hearing, 2)][sound_])


func _start() -> void:
	hearing = 0
	facing = 0.0
	_is_busy = false
	for speaker: AudioStreamPlayer3D in _speakers:
		speaker.volume_db = -60.0
		speaker.play()
	set_process(true)


func _stop() -> void:
	for speaker: AudioStreamPlayer3D in _speakers:
		speaker.stop()
	set_process(false)


func _process(delta: float) -> void:
	_speed = move_toward(_speed, station_.stick().x * TURN, delta * 110.0)
	facing = clampf(facing + _speed * delta, -REACH, REACH)
	var turn := deg_to_rad(-facing)
	station_.aim(global_transform * Transform3D(Basis(Vector3.UP, turn * 0.55), Vector3(0, 1.56, 0.42)))
	var nearest := -1
	for i: int in SOUNDS.size():
		var off := absf(facing - place_of(i))
		var way := deg_to_rad(place_of(i))
		_speakers[i].position = Vector3(sin(way) * 2.5, 1.56, 0.42 - cos(way) * 2.5)
		var loud := -60.0 if hearing > 2 else (LOUD[hearing] if i == RUMOUR else -5.0) - off / NARROW * 11.0
		_speakers[i].volume_db = move_toward(_speakers[i].volume_db, loud, delta * 60.0)
		if off < 6.0 and (nearest < 0 or off < absf(facing - place_of(nearest))):
			nearest = i
	_still = _still + delta if nearest >= 0 and hearing <= 2 else 0.0
	if nearest != _named:
		_named = nearest
		_still = 0.0
	elif nearest >= 0 and _still > 0.7 and _still - delta <= 0.7 and not _is_busy:
		Captions.say(self, NAMES[nearest], 2.4) # So that it can be played without hearing.


func _pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") and not event.is_echo() and not _is_busy and hearing <= 2:
		choose()


## Says that the sound faced now is the one.
func choose() -> void:
	if _named < 0:
		Captions.say(self, "Nothing there but the door.", 2.0)
	elif _named != RUMOUR:
		Captions.say(self, WRONG[_named], 3.0)
	else:
		_is_busy = true
		hearing += 1
		match hearing:
			1:
				_voice.speak("rome_brutus/stroke")
				await _voice.said
				if station_.in_use():
					Captions.say(self, "“I hear none, madam.”", 2.5)
			2:
				_voice.speak("rome_brutus/rumour")
				await _voice.said
			3:
				_voice.speak("rome_brutus/nothing")
				await _voice.said
				_finished()
		_is_busy = false


func _finished() -> void:
	times += 1
	if station_.in_use():
		Captions.say(self, "And now there is nothing. It is too early for a fray. She heard it all the same.", 5.0)
	await get_tree().create_timer(4.5, false).timeout
	Rome.play(self, "2.4")
	station_.leave()
