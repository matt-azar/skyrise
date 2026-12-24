class_name CathedralOrganEngine
extends Node3D
## The sound of the great organ. Tell it which keys are down in each division and which stops are drawn.
##
## A pipe is a voice of a polyphonic player, one player for each division where its pipes stand. Stops that are
## often drawn together are also recorded together (`together` in the data), so everything drawn with ten keys
## down still takes about a hundred voices. When there are too many, the oldest dying ones go first.
## Every voice speaks and repeats by itself. Letting go fades it: fast at first, then slowly, as stone does.

const FOLDER := "res://art/sounds/cathedral_organ/"
const BUS := &"CathedralOrgan"
const BOX_BUS := &"CathedralOrganBox" # The swell's, which muffles it when the shutters close.
const MOST := 104 # Voices in one division.
const POLYPHONY := 128
const LEVEL := -5.5 # Decibels for everything.
const EASE := 0.6 # How far the organ is turned down as more is drawn, so that loud and soft are both heard.
const SOFT := 0.3 # One soft stop alone gets this much more, or the church's own murmur covers it.
const MIDDLING := 4.0 # Decibels: a few stops together.
const CEILING := -5.5 # Leaves room for the echo, which is added after.
const SWELL := 3
const ECHO := 4
const FRONT := 5 # The chamade, out over the nave.
const CELESTE_TOP := 6.0
const FALL := 0.075 # Seconds in which most of a let-go pipe is gone.
const TAIL := 0.95
const TAIL_DB := -17.0
const SHAKE := 5.7 # Tremulant, times a second.
const SAG := 2.6 # Seconds for the wind to fail.

## Where each division's pipes are, from this node.
var places: Array[Vector3] = [Vector3(0, 1.6, -3.0), Vector3(-5.0, 1.8, -0.5), Vector3(0, 4.6, -2.6), Vector3(5.0, 1.8, -0.5), Vector3(0, -7, 20), Vector3(0, 0.4, 2.7)]
var pressure := 1.0 ## In the pipes, 0 to 1.
var wind := 1.0 ## What is sent up from below. The pressure follows it.
var box := 0.75 ## How far the swell's shutters are open.
var drawn: Dictionary[String, bool] = {}

var _speakers: Array[AudioStreamPlayer3D] = []
var _players: Array[AudioStreamPlaybackPolyphonic] = [null, null, null, null, null, null]
var _ranks: Dictionary[String, CathedralOrganRank] = {}
var _asked := false
var _keys: Array[Dictionary] = [{}, {}, {}, {}] # The keys held in each division.
var _plans: Array[Array] = [[], [], [], [], []] # What a key of each division sounds: {id, rank, up, db, beat, place}
var _sounding: Array[Dictionary] = [{}, {}, {}, {}, {}] # note -> {plan id: [voice, dB, pitch, place]}
var _dying: Array[Array] = [] # [voice, dB, place, seconds since, length]
var _count := PackedInt32Array([0, 0, 0, 0, 0, 0]) # Voices in use at each place, dying ones too.
var _registration_db := 0.0
var _time := 0.0
var _quiet := 0.0
var _filter: AudioEffectLowPassFilter


func _ready() -> void:
	_set_up_buses()
	for place: int in places.size():
		var many := AudioStreamPolyphonic.new()
		many.polyphony = POLYPHONY
		var speaker := AudioStreamPlayer3D.new()
		speaker.stream = many
		speaker.bus = BOX_BUS if place == SWELL else BUS
		speaker.unit_size = 11.0
		speaker.max_db = 0.0
		speaker.max_distance = 95.0
		speaker.panning_strength = 0.45
		speaker.attenuation_filter_db = 0.0
		speaker.position = places[place]
		add_child(speaker)
		_speakers.append(speaker)
	set_box(box)
	plan()
	set_process(false)


func _set_up_buses() -> void:
	Sounds.set_up()
	if AudioServer.get_bus_index(BUS) < 0:
		for id: StringName in [BUS, BOX_BUS]:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, id)
		AudioServer.set_bus_send(AudioServer.get_bus_index(BUS), Sounds.ROOM_BUS)
		AudioServer.set_bus_send(AudioServer.get_bus_index(BOX_BUS), BUS)
		# An organ fills the whole church, so it rings longer than a footstep in the loft does.
		var nave := AudioEffectReverb.new()
		nave.room_size = 0.93
		nave.damping = 0.42
		nave.spread = 1.0
		nave.predelay_msec = 45.0
		nave.predelay_feedback = 0.15
		nave.hipass = 0.05
		nave.dry = 0.9
		nave.wet = 0.24
		AudioServer.add_bus_effect(AudioServer.get_bus_index(BUS), nave)
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = CEILING
		limiter.release = 0.35
		AudioServer.add_bus_effect(AudioServer.get_bus_index(BUS), limiter)
		var filter := AudioEffectLowPassFilter.new()
		filter.resonance = 0.3
		AudioServer.add_bus_effect(AudioServer.get_bus_index(BOX_BUS), filter)
	_filter = AudioServer.get_bus_effect(AudioServer.get_bus_index(BOX_BUS), 0) as AudioEffectLowPassFilter


## Starts reading the pipes in the background, so that the first note is not late.
func warm_up() -> void:
	if _asked:
		return
	_asked = true
	for id: String in all_ranks():
		ResourceLoader.load_threaded_request(FOLDER + id + ".tres")


## Leaving in the middle of reading would leave half-read files behind.
func _exit_tree() -> void:
	if _asked:
		for id: String in all_ranks():
			if not _ranks.has(id):
				ResourceLoader.load_threaded_get(FOLDER + id + ".tres")


func is_ready() -> bool:
	return _asked and Array(all_ranks()).all(func(id: String) -> bool: return _ranks.has(id) or ResourceLoader.load_threaded_get_status(FOLDER + id + ".tres") == ResourceLoader.THREAD_LOAD_LOADED)


static func all_ranks() -> PackedStringArray:
	var found := PackedStringArray(["echo"])
	for d: int in CathedralOrganStops.ORDER.size():
		var division := CathedralOrganStops.division(d)
		for stop: Dictionary in division.stops:
			if not String(stop.rank).is_empty() and not found.has(String(stop.rank)):
				found.append(String(stop.rank))
		for group: Dictionary in division.together:
			found.append(String(group.id))
	return found


func rank(id: String) -> CathedralOrganRank:
	if not _ranks.has(id):
		_ranks[id] = (ResourceLoader.load_threaded_get(FOLDER + id + ".tres") if _asked else load(FOLDER + id + ".tres")) as CathedralOrganRank
	return _ranks[id]


# --- What is played -----------------------------------------------------------------------------------------

## The keys held in a division, with 1 for each. Couplers are the engine's own business.
func set_key(d: int, note: int, down: bool) -> void:
	if down:
		_keys[d][note] = 1
	else:
		_keys[d].erase(note)
	refresh()


func set_drawn(now: Dictionary[String, bool]) -> void:
	drawn = now.duplicate()
	plan()
	refresh()


func set_box(open: float) -> void:
	box = clampf(open, 0.0, 1.0)
	if _filter != null:
		_filter.cutoff_hz = lerpf(900.0, 15000.0, pow(box, 1.8))
	_level()


## Every key that a division sounds: its own, and those that couplers bring.
func notes_of(d: int) -> Dictionary:
	var notes: Dictionary = _keys[d].duplicate()
	for coupler: Dictionary in CathedralOrganStops.couplers():
		if int(coupler.to) != d or not drawn.has(String(coupler.id)):
			continue
		for note: int in _keys[int(coupler.from)]:
			var there := note + int(coupler.up)
			if there <= int(CathedralOrganStops.division(d).high):
				notes[there] = 1
	return notes


## Works out what one key of each division sounds with the stops that are drawn.
func plan() -> void:
	var power: Array[float] = [0.0, 0.0, 0.0, 0.0]
	for d: int in 4:
		var division := CathedralOrganStops.division(d)
		var wanted: Dictionary[String, Dictionary] = {}
		for stop: Dictionary in division.stops:
			if drawn.has(String(stop.id)) and not String(stop.rank).is_empty():
				wanted[String(stop.id)] = stop
				power[d] += db_to_linear(float(stop.db)) ** 2.0
		var voices: Array = []
		for group: Dictionary in division.together:
			if (group.of as Array).all(func(id: String) -> bool: return wanted.has(id)):
				voices.append({"id": String(group.id), "rank": String(group.id), "up": 0, "db": 0.0, "beat": 0.0, "place": d})
				for id: String in group.of:
					wanted.erase(id)
		for id: String in wanted:
			var stop := wanted[id]
			voices.append({"id": id, "rank": String(stop.rank), "up": int(stop.up), "db": float(stop.db), "beat": float(stop.get("beat", 0.0)), "place": FRONT if id == "chamade" else d})
		_plans[d] = voices
	_plans[ECHO] = [{"id": "echo", "rank": "echo", "up": 0, "db": -6.0, "beat": 0.6, "place": ECHO}] if drawn.has(CathedralOrganStops.NAMELESS) else []
	# The loudest manual, with what is coupled to it.
	var most := 0.0
	for d: int in 4:
		var sum := power[d]
		for coupler: Dictionary in CathedralOrganStops.couplers():
			if int(coupler.from) == d and int(coupler.to) != d and drawn.has(String(coupler.id)):
				sum += power[int(coupler.to)]
		most = maxf(most, sum)
	var sum_db := clampf(10.0 * log(maxf(most, 0.05)) / log(10.0), -11.0, 14.0)
	_registration_db = -EASE * sum_db + SOFT * maxf(MIDDLING - sum_db, 0.0)
	_level()


## Starts and stops pipes until what sounds is what should.
func refresh() -> void:
	var all: Dictionary = {}
	for d: int in 4:
		var notes := notes_of(d)
		if not _plans[ECHO].is_empty():
			all.merge(_keys[d])
		_settle(d, notes)
	_settle(ECHO, all)


func _settle(d: int, notes: Dictionary) -> void:
	var held := _sounding[d]
	for note: int in held.keys():
		var voices: Dictionary = held[note]
		for id: String in voices.keys():
			if not notes.has(note) or not _plans[d].any(func(part: Dictionary) -> bool: return part.id == id):
				_let_go(voices[id], note)
				voices.erase(id)
		if voices.is_empty():
			held.erase(note)
	if pressure <= 0.03:
		return
	for note: int in notes:
		for part: Dictionary in _plans[d]:
			if not (held.get(note, {}) as Dictionary).has(part.id):
				if not held.has(note):
					held[note] = {}
				var voice := _speak(note, part)
				if not voice.is_empty():
					held[note][part.id] = voice
				elif (held[note] as Dictionary).is_empty():
					held.erase(note)


func _speak(note: int, part: Dictionary) -> Array:
	var place := int(part.place)
	var from := rank(String(part.rank))
	var key := note + int(part.up)
	while key > from.highest(): # The highest pipes break back an octave.
		key -= 12
	var i := from.pipe_for(key)
	# Every pipe is a hair out of tune, and always by as much.
	var cents := fmod(absf(sin(float(note * 91 + hash(part.id) % 1000) * 12.9898) * 43758.5), 1.0) * 2.6 - 1.3
	if float(part.beat) > 0.0: # A celeste is sharp by so many waves a second, more in the treble.
		var hertz := 440.0 * pow(2.0, (key - 69) / 12.0)
		cents += 1200.0 * log(1.0 + float(part.beat) * pow(hertz / 262.0, 0.45) / hertz) / log(2.0)
	var pitch := pow(2.0, (key - from.keys[i]) / 12.0 + cents / 1200.0)
	var loud := float(part.db) + from.gains[i]
	_make_room(place)
	var player := _player(place)
	var voice := player.play_stream(from.pipes[i], 0.0, loud, pitch * _bend(), AudioServer.PLAYBACK_TYPE_DEFAULT, BUS)
	if voice == AudioStreamPlaybackPolyphonic.INVALID_ID:
		return []
	_count[place] += 1
	set_process(true)
	_quiet = 0.0
	return [voice, loud, pitch, place]


func _player(place: int) -> AudioStreamPlaybackPolyphonic:
	if _players[place] == null or not _speakers[place].playing:
		_speakers[place].play()
		_players[place] = _speakers[place].get_stream_playback() as AudioStreamPlaybackPolyphonic
	return _players[place]


func _let_go(voice: Array, note: int) -> void:
	# Big pipes take longer to fall silent.
	_dying.append([voice[0], voice[1], voice[3], 0.0, FALL * clampf(pow(2.0, (60 - note) / 24.0), 0.6, 2.2)])
	set_process(true)


## How many voices a division is using, dying ones too.
func voices_in(place: int) -> int:
	return _count[place]


func _make_room(place: int) -> void:
	if voices_in(place) < MOST:
		return
	for voice: Array in _dying:
		if voice[2] == place:
			_stop(voice[0], place)
			_dying.erase(voice)
			return
	# Nothing is dying: the oldest note loses its quietest pipe.
	for held: Dictionary in _sounding:
		for note: int in held:
			var softest := ""
			for id: String in held[note]:
				if held[note][id][3] == place and (softest.is_empty() or held[note][id][1] < held[note][softest][1]):
					softest = id
			if not softest.is_empty():
				_stop(held[note][softest][0], place)
				(held[note] as Dictionary).erase(softest)
				return


func _stop(voice: int, place: int) -> void:
	_count[place] -= 1
	if _players[place] != null:
		_players[place].stop_stream(voice)


func is_sounding(d: int, note: int) -> bool:
	return _sounding[d].has(note)


func hush() -> void:
	for d: int in 4:
		_keys[d].clear()
	refresh()


# --- Every frame while something sounds ------------------------------------------------------------------------

## What the wind does to every pipe's pitch.
func _bend() -> float:
	return 1.0 - 0.3 * pow(1.0 - pressure, 1.5)


func _level() -> void:
	var low := 24.0 * log(maxf(pressure, 0.02)) / log(10.0)
	for place: int in _speakers.size():
		var loud := LEVEL + _registration_db + low
		if place == SWELL:
			loud += lerpf(-15.0, 0.0, pow(box, 0.7))
		if place == SWELL and drawn.has("swell_tremulant") or place in [1, FRONT] and drawn.has("choir_tremulant"):
			loud += 1.1 * sin(_time * TAU * SHAKE)
		_speakers[place].volume_db = loud


func _process(delta: float) -> void:
	_time += delta
	var before := pressure
	var busy := 0
	for held: Dictionary in _sounding:
		busy += held.size()
	if wind < pressure:
		pressure = maxf(pressure - delta / SAG * (0.35 + 0.65 * minf(busy / 4.0, 1.0)), wind)
	else:
		pressure = minf(pressure + delta / 1.4, wind)
	var shaking := drawn.has("swell_tremulant") or drawn.has("choir_tremulant")
	if shaking or pressure != before:
		_level()
		var bend := _bend()
		for held: Dictionary in _sounding:
			for note: int in held:
				for id: String in held[note]:
					var voice: Array = held[note][id]
					var place := int(voice[3])
					var shake := place == SWELL and drawn.has("swell_tremulant") or place in [1, FRONT] and drawn.has("choir_tremulant")
					if shake or pressure != before:
						_players[place].set_stream_pitch_scale(voice[0], float(voice[2]) * bend * (1.0 + 0.0042 * sin(_time * TAU * SHAKE - 0.5) if shake else 1.0))
	if before <= 0.03 and pressure > 0.03:
		refresh() # Keys that were held through the silence.
	elif before > 0.03 and pressure <= 0.03:
		for d: int in 5:
			_settle(d, {})
	for i: int in range(_dying.size() - 1, -1, -1):
		var voice := _dying[i]
		voice[3] = float(voice[3]) + delta
		var gone := float(voice[3])
		var fall := float(voice[4])
		if gone > fall + TAIL:
			_stop(voice[0], voice[2])
			_dying.remove_at(i)
		elif _players[int(voice[2])] != null:
			var quieter := TAIL_DB * gone / fall if gone < fall else TAIL_DB - 38.0 * (gone - fall) / TAIL
			_players[int(voice[2])].set_stream_volume(voice[0], float(voice[1]) + quieter)
	if busy == 0 and _dying.is_empty() and is_equal_approx(pressure, wind):
		_quiet += delta
		if _quiet > 6.0:
			for place: int in _speakers.size():
				_speakers[place].stop()
				_players[place] = null
			set_process(false)


func set_wind(now: float) -> void:
	wind = clampf(now, 0.0, 1.0)
	set_process(true)
