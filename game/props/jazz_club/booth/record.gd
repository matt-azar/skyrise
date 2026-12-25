class_name LullBoothRecord
extends LullRecord
## A record with more on it than the band: the levels as the desk was ridden, a start and an
## end where the cutter went in and came out, and once, somebody who isn't in the band.

const VOICE := &"voice"
const FAINT_DB := -9.0 # Hardly there behind the band.

var disc: Dictionary = {}

var _levels: Dictionary[StringName, float] = {}
var _moves: Array = []
var _move := 0


func setup_disc(new_disc: Dictionary, old: bool) -> void:
	disc = new_disc
	_moves = disc.get("mix", [])
	setup(String(disc.tune), (disc.get("takes", {}) as Dictionary).duplicate(), old)
	if bool(disc.get("extra", false)):
		var sung: Array = [[0.0, 0.0]]
		for line: Array in _about.get("words", []):
			for word: Array in line:
				sung.append([float(word[0]), int(word[2]), 0.42, float(word[1])])
		_takes[String(VOICE)] = sung


func play(_from := 0.0) -> void:
	_levels.clear()
	_move = 0
	super()
	if not playing:
		return
	if _takes.has(String(VOICE)): # The band has no such part, so it is put in by hand.
		_live[VOICE] = LullNotes.make(VOICE)
		add_child(_live[VOICE])
		_live[VOICE].warm_up()
		_live[VOICE].volume_db = volume_db + TOGETHER_DB + FAINT_DB
		_next[VOICE] = 1
	var from := float(disc.get("from", 0.0))
	if from > 0.1:
		clock = from
		_speaker.play(from)
		var beat := LullTunes.beat_at(_about, from)
		for part: StringName in _next:
			var notes: Array = _takes[String(part)]
			while _next[part] < notes.size() and float(notes[_next[part]][0]) < beat:
				_next[part] += 1
		_mix(beat)


## The second it is over.
func end() -> float:
	var to := float(disc.get("to", 0.0))
	return to if to > 0.0 else float(_about.get("seconds", 60.0))


func whole() -> float:
	return float(_about.get("seconds", 60.0))


func _mix(now: float) -> void:
	super(now)
	while _move < _moves.size() and float(_moves[_move][0]) <= clock + 0.02:
		_levels[StringName(_moves[_move][1])] = float(_moves[_move][2])
		_move += 1
	for i: int in LullBand.PARTS.size():
		var part := LullBand.PARTS[i]
		var level := float(_levels.get(part, 0.0))
		if _all.get_sync_stream_volume(i) > -30.0:
			_all.set_sync_stream_volume(i, maxf(level, -60.0))
		if _live.has(part):
			_live[part].volume_db = volume_db + TOGETHER_DB + level
