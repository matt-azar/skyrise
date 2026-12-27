class_name CathedralChoirSingers
extends Node3D
## Recordings of the four parts of a choir, which follow whoever beats time. Each part
## comes from its own loudspeaker.
##
## A part's recording is a shelf of single notes (tools/audio/cathedral_choir.py), and
## this puts them together: each note starts on its beat and fades into the next, and
## one that is held goes back a little way and round again. So the pace can change at
## any moment, and a chord can be held as long as there is breath.

signal line_began(index: int)
## The last chord has begun, and waits to be closed.
signal last_chord
## The piece is over. `parts` are those that sang the last chord.
signal finished(piece: String, parts: Array[String])

const PARTS: Array[String] = ["treble", "alto", "tenor", "bass"]
const DATA := "res://data/cathedral/choir_pieces.json"
const JOIN := 0.07 # Seconds to go from one note to the next.
const BREATH := 0.2 # Seconds a line stops early, to breathe in.
const LUNGS := 7.0 # Seconds the last chord is held if nobody closes it.
const SLOWEST := 36.0
const FASTEST := 132.0
const FULL := 5.0 # Decibels at full voice.

## How strongly each part sings, from 0 (not at all) to 1.
var levels: Dictionary[String, float] = {"treble": 0.0, "alto": 0.0, "tenor": 0.0, "bass": 0.0}
var piece := ""
var pace := 60.0 ## Beats a minute.
var place := 0.0 ## Beats since the first note. Below 0 it is the beat before.
var is_singing := false
var is_held := false ## Keeps the chord until let go.

var _all: Dictionary = {}
var _about: Dictionary = {}
var _voices: Dictionary[String, Section] = {}
var _line := -1
var _waited := 0.0 # On the last chord.
var _is_closing := false
var _since_beat := INF
var _breathed := false


## One part: two players that take turns with the notes, and one for the ends of words.
class Section:
	var players: Array[AudioStreamPlayer3D] = []
	var gains: Array[float] = [0.0, 0.0]
	var speeds: Array[float] = [0.0, 0.0] # Of the gains, a second.
	var ending: AudioStreamPlayer3D
	var loud := 0.0 # Follows the level.
	var turn := 0
	var next := 0 # The next note.
	var at := 0.0 # Seconds into the note that sounds, or below 0 for silence.
	var notes: Array = []
	var ends: Array = []


func _ready() -> void:
	_all = Building.read_json(DATA)
	for part: String in PARTS:
		var voice := Section.new()
		for i: int in 3:
			var player := AudioStreamPlayer3D.new()
			player.unit_size = 7.0
			player.max_distance = 70.0
			player.attenuation_filter_cutoff_hz = 9000.0
			add_child(player)
			if i < 2:
				voice.players.append(player)
			else:
				voice.ending = player
		_voices[part] = voice
	set_process(false)


func pieces() -> Dictionary:
	return _all.pieces


func about(id: String) -> Dictionary:
	return (_all.pieces as Dictionary).get(id, {})


## Where a part's loudspeaker is, from this node.
func stand(part: String, at: Vector3) -> void:
	for player: AudioStreamPlayer3D in [_voices[part].players[0], _voices[part].players[1], _voices[part].ending]:
		player.position = at


## Puts a piece up. Whatever was being sung stops.
func open(id: String) -> void:
	stop()
	piece = id
	_about = about(id)
	pace = float(_about.pace)
	for part: String in PARTS:
		_voices[part].notes = _about.parts[part].notes
		_voices[part].ends = _about.parts[part].ends


func beats() -> float:
	return float(_about.get("beats", 0.0))


## Starts, one beat from now.
func begin() -> void:
	if piece.is_empty() or is_singing:
		return
	Sounds.set_up()
	for part: String in PARTS:
		var voice := _voices[part]
		var stream := load("res://art/sounds/cathedral_choir_%s_%s.ogg" % [piece, part]) as AudioStreamOggVorbis
		for player: AudioStreamPlayer3D in [voice.players[0], voice.players[1], voice.ending]:
			player.stream = stream
			player.bus = Sounds.ROOM_BUS
		voice.next = 0
		voice.at = -1.0
		voice.loud = levels[part]
	place = -1.0
	_line = -1
	_waited = 0.0
	_since_beat = 0.0
	_is_closing = false
	_breathed = false
	is_held = false
	is_singing = true
	set_process(true)


## A beat of the hand. The pace follows the time between two of them.
func beat() -> void:
	if not is_singing:
		return
	if is_waiting():
		close()
		return
	if _since_beat > 0.3 and _since_beat < 60.0 / SLOWEST * 1.25:
		pace = clampf(lerpf(pace, 60.0 / _since_beat, 0.65), SLOWEST, FASTEST)
		place += clampf(roundf(place) - place, -0.35, 0.35) * 0.6
	_since_beat = 0.0


## True while the last chord sounds and nobody has closed it.
func is_waiting() -> bool:
	return is_singing and not _is_closing and place >= beats() - 0.01


## Ends the last chord, or a piece that is given up.
func close() -> void:
	if not is_singing or _is_closing:
		return
	_is_closing = true
	_waited = 0.0
	var sang: Array[String] = []
	for part: String in PARTS:
		var voice := _voices[part]
		if voice.at >= 0.0:
			sang.append(part)
			_end_word(voice, (voice.ends as Array).size() - 1, 0.12)
	finished.emit(piece, sang)


## Stops at once.
func stop() -> void:
	is_singing = false
	is_held = false
	set_process(false)
	for part: String in PARTS:
		var voice := _voices[part]
		voice.at = -1.0
		voice.gains = [0.0, 0.0]
		voice.speeds = [0.0, 0.0]
		for player: AudioStreamPlayer3D in [voice.players[0], voice.players[1], voice.ending]:
			player.stop()


func _process(delta: float) -> void:
	_since_beat += delta
	if _is_closing:
		_waited += delta
		if _waited > 4.6:
			stop()
			return
	elif place >= beats():
		_waited += delta
		if _waited > LUNGS:
			close()
	else:
		_move(delta)
	for part: String in PARTS:
		_sound(_voices[part], levels[part], delta)


func _move(delta: float) -> void:
	var before := place
	place += delta * pace / 60.0
	if is_held and before >= 0.0: # The chord stays until the hand lets go.
		place = minf(place, floorf(before) + 0.96)
	if not _breathed and place > -0.55:
		_breathed = true
		Sounds.play(self, "cathedral_choir_breath", _voices.treble.players[0].position, -14.0)
	place = minf(place, beats())
	for part: String in PARTS:
		var voice := _voices[part]
		while voice.next < voice.notes.size() and float(voice.notes[voice.next][0]) <= place:
			voice.next += 1
			if voice.next == voice.notes.size() or float(voice.notes[voice.next][0]) > place:
				_start(voice, levels[part])
		_breathe(voice)
	var ends: Array = _about.ends
	var line := 0
	while line < ends.size() - 1 and place >= float(ends[line]):
		line += 1
	if place >= 0.0 and line != _line:
		_line = line
		line_began.emit(line)
	if place >= beats():
		_waited = 0.0
		last_chord.emit()


func _start(voice: Section, level: float) -> void:
	if level <= 0.0: # They come in, or leave off, with a new note.
		_hush(voice, 0.3)
		return
	var fresh := voice.at < 0.0
	voice.at = 0.0
	_play(voice, (voice.next - 1) * float(_all.note), 0.06 if fresh else JOIN)


## Goes to the other player, and lets the first fade.
func _play(voice: Section, from: float, fade: float) -> void:
	voice.speeds[voice.turn] = -1.0 / fade
	voice.turn = 1 - voice.turn
	voice.gains[voice.turn] = 0.0
	voice.speeds[voice.turn] = 1.0 / fade
	voice.players[voice.turn].volume_db = -80.0
	voice.players[voice.turn].play(from)


func _hush(voice: Section, fade: float) -> void:
	voice.at = -1.0
	for i: int in 2:
		voice.speeds[i] = -1.0 / fade


## At the end of a line they finish the word and breathe in.
func _breathe(voice: Section) -> void:
	if voice.at < 0.0:
		return
	for i: int in voice.ends.size() - 1:
		var end := float(voice.ends[i][0])
		if place < end and place > end - BREATH * pace / 60.0 and voice.next < voice.notes.size() and float(voice.notes[voice.next][0]) >= end:
			_end_word(voice, i, 0.08)


func _end_word(voice: Section, i: int, fade: float) -> void:
	_hush(voice, fade)
	voice.ending.volume_db = linear_to_db(maxf(voice.loud, 0.001)) + FULL
	var from := float(voice.ends[i][1])
	var long := float(voice.ends[i][2])
	voice.ending.play(from)
	# A tween of their own ends with them. A timer would still go off after the floor is gone.
	create_tween().tween_callback(func() -> void:
		var now := voice.ending.get_playback_position() - from
		if now > 0.0 and now > long - 0.3: # The next one on the shelf is not part of this.
			voice.ending.stop()).set_delay(long - 0.04)


func _sound(voice: Section, level: float, delta: float) -> void:
	voice.loud = move_toward(voice.loud, level, delta * 0.9)
	if voice.at >= 0.0:
		voice.at += delta
		if level <= 0.0 and voice.loud < 0.02:
			_hush(voice, 0.1)
		elif voice.at >= float(_all.hold_at) - delta * 0.5: # Round again, for as long as the note lasts.
			var note: Array = voice.notes[voice.next - 1]
			var back := float(note[3]) + voice.at - float(_all.hold_at)
			_play(voice, (voice.next - 1) * float(_all.note) + back, float(_all.fade))
			voice.at = back
	for i: int in 2:
		if voice.speeds[i] == 0.0:
			continue
		voice.gains[i] = clampf(voice.gains[i] + voice.speeds[i] * delta, 0.0, 1.0)
		if voice.gains[i] == 0.0 and voice.speeds[i] < 0.0:
			voice.speeds[i] = 0.0
			voice.players[i].stop()
			continue
		# Two sounds that have nothing to do with each other cross at equal power.
		voice.players[i].volume_db = linear_to_db(maxf(sin(voice.gains[i] * PI / 2.0) * voice.loud, 0.0001)) + FULL
