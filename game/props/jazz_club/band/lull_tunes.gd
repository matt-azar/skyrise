class_name LullTunes
## What is known of the band's tunes: data/jazz_club/tunes.json, written by tools/audio/jazz_club_band.py.

const PATH := "res://data/jazz_club/tunes.json"
const SOUNDS := "res://art/sounds/jazz_band/"
const ORDER: Array[String] = ["st_louis_blues", "after_youve_gone", "royal_garden_blues", "saints", "the_lull", "nobody_blues"]
## How low and high each part can play, as MIDI notes.
const REACH: Dictionary[StringName, Vector2i] = {
	&"piano": Vector2i(36, 96), &"bass": Vector2i(28, 57), &"drums": Vector2i(35, 59), &"guitar": Vector2i(43, 81),
	&"trumpet": Vector2i(54, 84), &"tenor": Vector2i(45, 76), &"clarinet": Vector2i(52, 89), &"trombone": Vector2i(41, 72), &"voice": Vector2i(52, 76),
}
## Where the easy keys start on each instrument.
const HOME: Dictionary[StringName, int] = {
	&"piano": 48, &"bass": 28, &"drums": 35, &"guitar": 48, &"trumpet": 55, &"tenor": 48, &"clarinet": 58, &"trombone": 45, &"voice": 55,
}

static var _book: Dictionary = {}


static func book() -> Dictionary:
	if _book.is_empty():
		_book = JSON.parse_string(FileAccess.get_file_as_string(PATH)) as Dictionary
	return _book


static func of(id: String) -> Dictionary:
	return (book().tunes as Dictionary).get(id, {}) as Dictionary


static func stream(id: String, part: StringName) -> AudioStream:
	var path := "%s%s_%s.ogg" % [SOUNDS, id, part]
	var recording := load(path) as AudioStreamOggVorbis
	recording.loop = false
	return recording


## Beats since the start at a moment of a tune, in seconds.
static func beat_at(about: Dictionary, seconds: float) -> float:
	var beats: Array = about.beats
	var last := beats.size() - 1
	if seconds <= float(beats[0]):
		return (seconds - float(beats[0])) * float(about.tempo) / 60.0
	if seconds >= float(beats[last]):
		return last + (seconds - float(beats[last])) * float(about.tempo) / 60.0
	var i := clampi(beats.bsearch(seconds) - 1, 0, last - 1)
	return i + (seconds - float(beats[i])) / maxf(float(beats[i + 1]) - float(beats[i]), 0.001)


static func seconds_at(about: Dictionary, beat: float) -> float:
	var beats: Array = about.beats
	var i := clampi(floori(beat), 0, beats.size() - 2)
	return lerpf(float(beats[i]), float(beats[i + 1]), beat - i)


## The chord at a beat: its name, root, tones and the notes that fit it.
static func chord_at(about: Dictionary, beat: float) -> Dictionary:
	var bars: Array = about.chords
	var bar := clampi(floori(beat / 4.0), 0, bars.size() - 1)
	var into := beat - bar * 4.0
	var found := String(bars[bar][0][1])
	for change: Array in bars[bar]:
		if float(change[0]) <= into + 0.01:
			found = change[1]
	return chord(found)


static func chord(id: String) -> Dictionary:
	var known: Dictionary = (book().chords as Dictionary)[id]
	var result := {"name": shown(id), "root": int(known.root), "tones": [], "scale": []}
	for key: String in ["tones", "scale"]:
		for note: Variant in known[key]:
			(result[key] as Array).append(int(note))
	return result


## A chord's name as it is written on a part.
static func shown(id: String) -> String:
	return id.replace("maj7", "M7").replace("dim", "°7").replace("7+5", "7+").replace("C#", "C♯").replace("F#", "F♯").replace("b", "♭")


## The section at a beat, or an empty dictionary once the tune is over.
static func section_at(about: Dictionary, beat: float) -> Dictionary:
	var bar := maxi(floori(beat / 4.0), 0)
	for section: Dictionary in about.sections:
		if bar >= int(section.bar) and bar < int(section.bar) + int(section.bars):
			return section
	return {}


## Who has the solo or the tune at a beat.
static func leader_at(about: Dictionary, beat: float) -> StringName:
	var section := section_at(about, beat)
	if section.is_empty():
		return &""
	for solo: Dictionary in section.solos:
		if beat >= int(solo.bar) * 4.0 - 0.01 and beat < (int(solo.bar) + int(solo.bars)) * 4.0 - 0.01:
			return StringName(solo.part)
	return StringName(section.lead)


## The note that lies `step` places up from the bottom of an instrument, of the notes that fit a chord.
static func ladder_note(part: StringName, step: int, chord_: Dictionary) -> int:
	var reach := REACH[part]
	if part == &"drums":
		return LullNotes.KIT.keys()[posmod(step, LullNotes.KIT.size())]
	if part == &"bass": # The bottom key is always the root, then up the chord.
		var tones: Array = chord_.tones
		var root := reach.x
		while root % 12 != int(chord_.root):
			root += 1
		var up := posmod(int(tones[posmod(step, tones.size())]) - int(chord_.root), 12)
		var note := root + up + 12 * floori(float(step) / tones.size())
		while note > reach.y:
			note -= 12
		return maxi(note, reach.x)
	var fits: Array = chord_.scale
	var home := HOME[part]
	# Counted from the note nearest the middle, so that the keys keep their places as the chords go by.
	var ladder: Array[int] = []
	for note: int in range(reach.x, reach.y + 1):
		if note % 12 in fits:
			ladder.append(note)
	var middle := 0
	for i: int in ladder.size():
		if absi(ladder[i] - home - 12) < absi(ladder[middle] - home - 12):
			middle = i
	return ladder[clampi(middle - 5 + step, 0, ladder.size() - 1)]


## A line of a song as it is written. Syllables that end with a hyphen run on.
static func text_of(line: Array) -> String:
	var text := ""
	for word: Array in line:
		var syllable := String(word[3])
		text += syllable.trim_suffix("-") if syllable.ends_with("-") else syllable + " "
	return text.strip_edges(false, true)


## A note of a melody brought to where the voice is comfortable.
static func sung(note: int) -> int:
	while note > 74:
		note -= 12
	while note < 50:
		note += 12
	return note
