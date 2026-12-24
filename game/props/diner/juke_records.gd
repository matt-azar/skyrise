class_name DinerJukeRecords
## The twenty sides in the Stardial. A side is a number: twice its slot, and one more for K, the flip side.
## J7 is slot 6 (they are numbered 1 to 9, then 0) and its first side, 12.
##
## tools/audio/diner_juke.py writes the list, with the time of every beat in the songs it plays.

const FILE := "res://data/diner/juke.json"
const SOUND := "diner_juke_"
const LETTERS := "JK"
const NUMBERS := "1234567890"

static var _sides: Array[Dictionary] = []


static func all() -> Array[Dictionary]:
	if _sides.is_empty():
		for slot: Array in Building.read_json(FILE).slots:
			for side: Dictionary in slot:
				_sides.append(side)
	return _sides


static func side(index: int) -> Dictionary:
	return all()[index] if index >= 0 and index < all().size() else {}


static func find(id: String) -> int:
	for i: int in all().size():
		if all()[i].id == id:
			return i
	return -1


static func title(index: int) -> String:
	return side(index).get("title", "")


## What to press for it, such as "J7".
static func code(index: int) -> String:
	return LETTERS[index % 2] + NUMBERS[index / 2]


static func index_of(letter: int, number: int) -> int:
	return number * 2 + letter


## Which of the twelve keys an event presses: 0 and 1 for J and K, 2 to 11 for 1 to 0, or -1.
static func key_of(event: InputEvent) -> int:
	if not event is InputEventKey or not event.is_pressed() or event.is_echo():
		return -1
	var key := (event as InputEventKey).physical_keycode
	match key:
		KEY_J: return 0
		KEY_K: return 1
		KEY_0, KEY_KP_0: return 11
	if key >= KEY_1 and key <= KEY_9:
		return 2 + key - KEY_1
	if key >= KEY_KP_1 and key <= KEY_KP_9:
		return 2 + key - KEY_KP_1
	return -1


## Which beat a song is on after some seconds. Swung songs hurry their off-beats, so this counts them as even.
static func beat_at(index: int, seconds: float) -> float:
	var about := side(index)
	if not about.has("tempo"):
		return -1.0
	var beat := (seconds - float(about.first)) * float(about.tempo) / 60.0
	var long := float(about.swing)
	var part := beat - floorf(beat)
	return floorf(beat) + (part * 0.5 / long if part < long else 0.5 + (part - long) * 0.5 / (1.0 - long))


## The seconds at which a beat falls. The other way round from `beat_at`.
static func time_of(index: int, beat: float) -> float:
	var about := side(index)
	var long := float(about.swing)
	var part := beat - floorf(beat)
	var played := floorf(beat) + (part * 2.0 * long if part < 0.5 else long + (part - 0.5) * 2.0 * (1.0 - long))
	return float(about.first) + played * 60.0 / float(about.tempo)


## The chord under a beat, such as "Bb7", or empty.
static func chord_at(index: int, beat: float) -> String:
	var about := side(index)
	if not about.has("chords") or beat < 0.0:
		return ""
	var bars := String(about.chords).split(" ")
	var bar := beat / float(about.bar)
	if int(bar) >= bars.size():
		return ""
	var halves := bars[int(bar)].split(",")
	return halves[int((bar - floorf(bar)) * halves.size())]


## A chord's root in half steps above A, from 0 to 11.
static func root_of(chord: String) -> int:
	if chord.is_empty():
		return 0
	var root: int = {"A": 0, "B": 2, "C": 3, "D": 5, "E": 7, "F": 8, "G": 10}.get(chord[0], 0)
	if chord.length() > 1:
		root += 1 if chord[1] == "#" else -1 if chord[1] == "b" else 0
	return posmod(root, 12)


static func is_minor(chord: String) -> bool:
	return "m" in chord and not "maj" in chord
