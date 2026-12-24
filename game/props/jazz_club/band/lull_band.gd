class_name LullBand
extends Node3D
## The band at the Lull. Nobody is on the stand, and it plays. Each part has a speaker at its
## place, and all start together, so leaving one out is silence there. See "Sharing" in
## docs/jazz_club.md. The tunes are made by tools/audio/jazz_club_band.py.

signal started(tune: String)
signal ended(tune: String)
signal beat(number: int)
## A new section of the tune began, counting from 0.
signal chorus(number: int)
## A note that the player played.
signal struck(part: StringName, note: int, force: float)
## The player sat in, or got up, when `part` is empty.
signal sat(part: StringName)
## The player took a solo, and somebody clapped.
signal applauded(part: StringName)

const GROUP := &"jazz_club_band"
const PARTS: Array[StringName] = [&"piano", &"bass", &"drums", &"guitar", &"trumpet", &"tenor", &"clarinet", &"trombone"]
## Where each part stands, from the middle of the front of the stage. +x is to the back.
const PLACES: Dictionary[StringName, Vector3] = {
	&"piano": Vector3(1.6, 1.0, -2.6), &"bass": Vector3(3.3, 1.1, -0.6), &"drums": Vector3(3.1, 0.8, 1.0), &"guitar": Vector3(3.1, 0.7, 2.6),
	&"trumpet": Vector3(1.5, 1.2, 0.3), &"tenor": Vector3(1.4, 1.0, 1.4), &"clarinet": Vector3(1.5, 1.1, 2.5), &"trombone": Vector3(1.9, 1.2, 3.4),
}
const UNIT := 5.0
const FAR := 48.0
const ALONE_DB := -9.0 # When it plays because nobody is there.
const QUIET_GUITAR := -9.0
const SILENT := -80.0
const MOST_NOTES := 700 # In one take.
const FEWEST_NOTES := 8 # That are worth keeping.
const BETWEEN := Vector2(14.0, 26.0) # Seconds between tunes when it plays on by itself.
## Who plays while the club is hiding: chamber music never hurt anybody.
const CHAMBER: Array[StringName] = [&"piano", &"bass", &"clarinet"]

var tune := ""
var playing := false
## Seconds into the tune.
var clock := 0.0
## The part the player has, or "".
var sitting := &""
## True while it plays by itself, quietly, with nobody asking.
var alone := false
var counting := false
## The guitar's amplifier. Without it a guitar is hardly heard.
var amplified := true:
	set(on):
		amplified = on
		_apply()

var _about: Dictionary = {}
var _speakers: Dictionary[StringName, AudioStreamPlayer3D] = {}
var _live: Dictionary[StringName, LullNotes] = {}
var _levels: Dictionary[StringName, float] = {}
var _duck := 0.0
var _beat := -1
var _section := -1
var _checks := 0
var _take: Array = []
var _open: Dictionary[int, int] = {} # Notes held, by their place in the take.
var _solo_notes := 0
var _solo_was := &""
var _wave := -1 # The section the player waved for.
var _next_alone := -1.0
var _watching := 0.0
var _heard := false
var _club: Lull


## The band on the floor a node is part of, or null, such as in a test of one prop.
static func of(node: Node) -> LullBand:
	return node.get_tree().get_first_node_in_group(GROUP) as LullBand if node.is_inside_tree() else null


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	for part: StringName in PARTS:
		_levels[part] = 0.0
	set_process(false)
	FloorManager.when_complete(_settle)


func _settle() -> void:
	_club = Lull.of(self)
	if _club != null:
		_club.raided.connect(_on_raided)
		set_process(true)


# --- The tune

func tunes() -> Array[String]:
	return LullTunes.ORDER.duplicate()


## title, composer, year, tempo, key, bars, seconds, sections, chords, words and more.
func about(tune_id: String) -> Dictionary:
	return LullTunes.of(tune_id)


func play(tune_id: String) -> void:
	if LullTunes.of(tune_id).is_empty():
		push_error("The band has no tune " + tune_id)
		return
	if playing:
		stop()
	alone = false
	counting = false
	_next_alone = -1.0
	_start(tune_id)


func _start(tune_id: String) -> void:
	tune = tune_id
	_about = LullTunes.of(tune_id)
	clock = 0.0
	_beat = -1
	_section = -1
	_checks = 0
	_wave = -1
	_solo_was = &""
	_make_speakers()
	for part: StringName in PARTS:
		_speakers[part].stream = LullTunes.stream(tune, part)
	playing = true
	_apply()
	_roll(0.0)
	if sitting != &"":
		_begin_take()
	set_process(true)
	started.emit(tune)


func stop() -> void:
	_heard = true # Whoever stopped it knows about it.
	counting = false
	_next_alone = -1.0
	if not playing:
		return
	playing = false
	for part: StringName in _speakers:
		_speakers[part].stop()
	_end_take()
	ended.emit(tune)


## Counts four and plays. Safe to call twice.
func count_in(tune_id: String) -> void:
	if playing:
		stop()
	counting = true
	alone = false
	var each := 60.0 / float(LullTunes.of(tune_id).tempo)
	var wait := each * (2.0 if each < 0.45 else 1.0)
	var sticks := _voice(&"drums")
	sticks.warm_up()
	_make_speakers()
	for part: StringName in PARTS: # Read now, so that nothing is late.
		LullTunes.stream(tune_id, part)
	for i: int in 2 if wait != each else 0:
		sticks.strike(37, 0.7)
		await get_tree().create_timer(wait, false).timeout
		if not counting:
			return
	for i: int in 4:
		sticks.strike(37, 0.7)
		await get_tree().create_timer(each - (LullTunes.seconds_at(LullTunes.of(tune_id), 0.0) if i == 3 else 0.0), false).timeout
		if not counting:
			return
	play(tune_id)


func _make_speakers() -> void:
	if not _speakers.is_empty():
		return
	Sounds.set_up()
	for part: StringName in PARTS:
		var speaker := AudioStreamPlayer3D.new()
		speaker.name = String(part).capitalize()
		speaker.bus = Sounds.ROOM_BUS
		speaker.unit_size = UNIT
		speaker.max_distance = FAR
		speaker.max_db = 3.0
		speaker.position = PLACES[part]
		add_child(speaker)
		_speakers[part] = speaker


## Starts or moves every speaker at once. The sound is held meanwhile, so none is ahead.
func _roll(from: float) -> void:
	AudioServer.lock()
	for part: StringName in PARTS:
		_speakers[part].play(from)
	AudioServer.unlock()


func beat_now() -> float:
	return LullTunes.beat_at(_about, clock) if not _about.is_empty() else 0.0


func chord_now() -> Dictionary:
	if _about.is_empty():
		return LullTunes.chord("Eb6")
	return LullTunes.chord_at(_about, maxf(beat_now() + 0.12, 0.0)) # A note played just before the bar belongs to it.


## The chord that comes after this one, and how many beats until it does.
func chord_next() -> Dictionary:
	if _about.is_empty():
		return {}
	var now := maxf(beat_now() + 0.12, 0.0)
	var here: String = LullTunes.chord_at(_about, now).name
	for i: int in range(1, 33):
		var at := floorf(now) + i
		if at >= int(_about.bars) * 4:
			break
		var found := LullTunes.chord_at(_about, at)
		if found.name != here:
			found["beats"] = at - now
			return found
	return {}


## The section being played: id, name, bar, bars, lead and solos (each part, bar and bars).
func section_now() -> Dictionary:
	return LullTunes.section_at(_about, beat_now()) if playing else {}


## Who has the solo or the tune now. The player, if they waved for it.
func leader_now() -> StringName:
	if not playing:
		return &""
	return sitting if _wave >= 0 and _wave == _section else LullTunes.leader_at(_about, beat_now() + 0.05)


func next_solo(part: StringName) -> float:
	if not playing:
		return -1.0
	var now := beat_now()
	if part == leader_now() and part != &"":
		return 0.0
	var best := -1.0
	for i: int in (_about.sections as Array).size():
		var section: Dictionary = _about.sections[i]
		if i == _wave and part == sitting and int(section.bar) * 4.0 > now:
			best = int(section.bar) * 4.0 - now
			break
		for solo: Dictionary in section.solos:
			if StringName(solo.part) == part and int(solo.bar) * 4.0 > now and best < 0.0:
				best = int(solo.bar) * 4.0 - now
	return best


## Beats left of the solo that is going on, or 0.
func solo_left() -> float:
	if not playing:
		return 0.0
	var section := section_now()
	if section.is_empty():
		return 0.0
	var now := beat_now()
	if not (_wave >= 0 and _wave == _section):
		for solo: Dictionary in section.solos:
			if now < (int(solo.bar) + int(solo.bars)) * 4.0 and now >= int(solo.bar) * 4.0 - 0.1:
				return (int(solo.bar) + int(solo.bars)) * 4.0 - now
	return (int(section.bar) + int(section.bars)) * 4.0 - now


## The player waves for a solo: the next section is theirs, and whoever had it lies out.
func wave() -> bool:
	if not playing or sitting == &"":
		return false
	var sections: Array = _about.sections
	for i: int in range(_section + 1, sections.size()):
		if int(sections[i].bars) >= 8:
			_wave = i
			return true
	return false


## The chorus the player's own riff belongs in, if the band is there: {"from", "beats", "solo"}.
## The horns of the band lie out of it when the arranger's desk has a riff on the stand.
func riff_now() -> Dictionary:
	var section := section_now()
	if section.is_empty() or tune != "nobody_blues" or String(section.id) != "riff":
		return {}
	return {"from": int(section.bar) * 4.0, "beats": int(section.bars) * 4.0, "solo": &""}


## What the band would play if somebody only nodded: the next tune on the list.
func up_next() -> String:
	return LullTunes.ORDER[(LullTunes.ORDER.find(tune) + 1) % LullTunes.ORDER.size()]


## Notes that the player has played a part with the band. True once they have had every chair.
func sat_in_all(part: StringName) -> bool:
	var chairs: Dictionary = _memory().get_or_add("chairs", {})
	chairs[String(part)] = true
	return chairs.size() >= PARTS.size()


## False for the part the player has.
func is_free(part: StringName) -> bool:
	return part != sitting


func scale_note(part: StringName, step: int) -> int:
	return LullTunes.ladder_note(part, step, chord_now())


# --- The player

func sit_in(part: StringName) -> void:
	if sitting != &"":
		get_up()
	sitting = part
	_voice(part).warm_up()
	alone = false
	_apply()
	if playing:
		_begin_take()
	sat.emit(part)


func get_up() -> void:
	if sitting == &"":
		return
	_end_take()
	_live[sitting].hush()
	sitting = &""
	_wave = -1
	_solo_was = &""
	_apply()
	sat.emit(&"")


## Sounds a note at a part's place. It is the player's, and kept, if that part is theirs.
func sound_note(part: StringName, note: int, force: float, scoop := 0.0) -> void:
	_voice(part).strike(note, force, scoop)
	if part != sitting and part != &"voice":
		return
	struck.emit(part, note, force)
	if not playing:
		return
	if part == leader_now():
		_solo_notes += 1
	if part == sitting and not _take.is_empty() and _take.size() <= MOST_NOTES:
		_open[note] = _take.size()
		_take.append([snappedf(beat_now(), 0.01), note, snappedf(force, 0.01), 0.25])


func let_go(part: StringName, note: int, falling := 0.0) -> void:
	_voice(part).let_go(note, falling)
	if part == sitting and _open.has(note) and not _take.is_empty():
		var kept: Array = _take[_open[note]]
		kept[3] = snappedf(clampf(beat_now() - float(kept[0]), 0.1, 16.0), 0.01)
		_open.erase(note)


func pedal(part: StringName, down: bool) -> void:
	_voice(part).pedal(down)


## What the player has played of a tune, by part: [[from, to], [beat, note, force, beats], ...].
## They had the part from one beat to another, and the rest are their notes.
func takes(tune_id: String) -> Dictionary:
	return (_memory().get_or_add("takes", {}) as Dictionary).get(tune_id, {}) as Dictionary


func forget_take(tune_id: String, part: StringName) -> void:
	takes(tune_id).erase(String(part))


func _memory() -> Dictionary:
	if _club != null:
		return _club.memory.get_or_add("band", {}) as Dictionary
	if not has_meta(&"memory"):
		set_meta(&"memory", {})
	return get_meta(&"memory") as Dictionary


func _begin_take() -> void:
	_take = [[snappedf(maxf(beat_now(), 0.0), 0.01), 0.0]]
	_open.clear()


## Keeps the last take of each part of each tune, unless it is hardly there and a fuller one is.
func _end_take() -> void:
	var take := _take
	_take = []
	_open.clear()
	if take.size() <= FEWEST_NOTES or sitting == &"" or sitting == &"voice":
		return
	take[0][1] = snappedf(minf(beat_now(), int(_about.bars) * 4.0), 0.01)
	var kept: Dictionary = (_memory().get_or_add("takes", {}) as Dictionary).get_or_add(tune, {})
	if take.size() * 3 >= (kept.get(String(sitting), []) as Array).size():
		kept[String(sitting)] = take


func _voice(part: StringName) -> LullNotes:
	if not _live.has(part):
		var made := LullNotes.make(part)
		made.position = PLACES.get(part, Vector3(0.9, 1.4, -0.2))
		_live[part] = made
		add_child(made)
		_apply()
	return _live[part]


# --- How loud

func set_level(part: StringName, volume_db: float) -> void:
	_levels[part] = volume_db
	_apply()


func duck(by_db: float) -> void:
	_duck = absf(by_db)
	_apply()


func _apply() -> void:
	var all := -_duck + (ALONE_DB if alone else 0.0)
	var hiding := _club != null and _club.hiding
	var section: Dictionary = _about.sections[_section] if _section >= 0 and _section < (_about.get("sections", []) as Array).size() else {}
	for part: StringName in _speakers:
		var out := part == sitting or hiding and part not in CHAMBER
		if not out and not section.is_empty():
			out = _wave == _section and _wave >= 0 and _is_soloist(section, part) or _gives_way(section, part)
		var behind := -8.0 if sitting == &"voice" and not section.is_empty() and _has_words(section) and _is_soloist(section, part) else 0.0
		_speakers[part].volume_db = SILENT if out else all + _levels[part] + behind + (QUIET_GUITAR if part == &"guitar" and not amplified else 0.0)
	for part: StringName in _live:
		_live[part].volume_db = -_duck + _levels.get(part, 0.0) + (QUIET_GUITAR if part == &"guitar" and not amplified else 0.0) - (12.0 if hiding and part == &"drums" else 0.0) # There is a cloth over them.


func _is_soloist(section: Dictionary, part: StringName) -> bool:
	return part == StringName(section.lead) or (section.solos as Array).any(func(solo: Dictionary) -> bool: return StringName(solo.part) == part)


func _has_words(section: Dictionary) -> bool:
	var from := int(section.bar) * 4.0 - 1.0
	var to := (int(section.bar) + int(section.bars)) * 4.0
	return (_about.words as Array).any(func(line: Array) -> bool: return float(line[0][0]) >= from - 4.0 and float(line[0][0]) < to)


## In the riff chorus of the band's own blues the horns lie out if somebody has put another
## riff on the stand, which the arranger's desk then plays through `sound_note`.
func _gives_way(section: Dictionary, part: StringName) -> bool:
	if _club == null or String(section.id) != "riff" or tune != "nobody_blues" or part not in [&"trumpet", &"tenor", &"clarinet", &"trombone"]:
		return false
	return int((_club.memory.get("desk", {}) as Dictionary).get("current", -1)) >= 0


# --- Time

func _process(delta: float) -> void:
	if playing:
		_follow(delta)
	elif _club != null:
		_wait(delta)


func _follow(delta: float) -> void:
	clock += delta
	var lead := _speakers[&"bass"]
	if lead.playing: # Held to what is heard, unless the game's clock runs faster than sound, as it does in tests.
		var heard := lead.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		if heard > 0.0 and absf(heard - clock) < 0.3:
			clock += (heard - clock) * minf(delta * 4.0, 1.0)
		if _checks < 3 and heard > 0.03:
			_checks += 1
			_line_up()
	var now := beat_now()
	var whole := floori(now)
	if whole > _beat and whole >= 0:
		_beat = whole
		beat.emit(_beat)
		_on_beat(now)
	if clock >= float(_about.seconds):
		var was_alone := alone
		stop()
		if was_alone and _club != null:
			_next_alone = randf_range(BETWEEN.x, BETWEEN.y)


## If the first moment split the speakers over two gulps of sound, starts them again before the first beat.
func _line_up() -> void:
	AudioServer.lock()
	var first := _speakers[&"bass"].get_playback_position()
	var apart := false
	for part: StringName in PARTS:
		if absf(_speakers[part].get_playback_position() - first) > 0.0005:
			apart = true
	AudioServer.unlock()
	if apart:
		_roll(first)


func _on_beat(now: float) -> void:
	var sections: Array = _about.sections
	for i: int in sections.size():
		if floori(now / 4.0) >= int(sections[i].bar) and floori(now / 4.0) < int(sections[i].bar) + int(sections[i].bars) and i != _section:
			_section = i
			_apply()
			chorus.emit(i)
	var leader := leader_now()
	if leader != _solo_was:
		if _solo_was != &"" and _solo_was == sitting and _solo_notes >= 5:
			Lull.mark(self, "solo")
			applaud()
		_solo_was = leader
		_solo_notes = 0


## From the tables, where nobody is sitting.
func applaud() -> void:
	Sounds.play(self, "radio_applause_polite", Vector3(-5.0, 0.8, 0.5), -13.0)
	Captions.say(self, "(Applause, from the tables. Not much. Well meant.)", 4.0)
	applauded.emit(sitting)


# --- By itself

## The first time somebody comes into the hall it is already playing, and goes on when it wants to.
func _wait(delta: float) -> void:
	_watching += delta
	if _next_alone > 0.0:
		_next_alone -= delta
		if _next_alone <= 0.0:
			_play_alone(up_next())
		return
	if _heard or counting or _watching < 0.5:
		return
	_watching = 0.0
	if _club.player_place() == "hall" and not _club.hiding:
		_heard = true
		_play_alone("st_louis_blues")


func _play_alone(tune_id: String) -> void:
	if _club.hiding:
		return
	alone = true
	_start(tune_id)


func _on_raided(_hiding: bool) -> void:
	if playing or counting:
		stop()
	_apply()
	if not _hiding and _heard:
		_next_alone = 9.0


func _exit_tree() -> void:
	for part: StringName in _speakers:
		_speakers[part].stop()
