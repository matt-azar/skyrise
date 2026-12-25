class_name LullDeskRiffs
extends Node
## The riffs the player has written, and the horns that play the one on the stand: behind
## the solos of "Blues for Nobody in Particular", and by themselves when its turn comes.

signal changed

const GROUP := &"lull_desk_riffs"
const TUNE := "nobody_blues"
const KEY := 5 # F.
const MOST := 6
const BARS: Array[int] = [5, 10, 5, 5, 10, 11, 5, 2, 7, 0, 5, 0] # The root of each bar.
const DIM := 11 # The bar on B is a diminished chord.
const BEHIND: Array[StringName] = [&"trumpet", &"tenor", &"guitar"] # Solos with nothing written behind them.
const HORNS: Array[StringName] = [&"trumpet", &"tenor", &"clarinet", &"trombone"]
const QUIETLY := 0.5 # While the band plays by itself.

## The riff being heard, from 0 to 32 eighths, or -1.
var at := -1.0

var _last := -1.0
var _held: Array[Array] = [] # [beat, part, note]


static func of(node: Node) -> LullDeskRiffs:
	return node.get_tree().get_first_node_in_group(GROUP) as LullDeskRiffs


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	var club := Lull.of(self)
	if club != null:
		club.restored.connect(func() -> void: changed.emit())


func memory() -> Dictionary:
	var club := Lull.of(self)
	return club.memory.get_or_add("desk", {}) as Dictionary if club != null else get_meta(&"alone", {}) as Dictionary


## Every riff sent to the stand, oldest first.
func all() -> Array:
	return memory().get_or_add("riffs", []) as Array


## The one on the stand, or an empty dictionary.
func current() -> Dictionary:
	var riffs := all()
	var which := int(memory().get("current", -1))
	return riffs[which] if which >= 0 and which < riffs.size() else {}


func choose(which: int) -> void:
	memory()["current"] = which
	changed.emit()


## Puts a riff on the stand, in place of one with the same name.
func send(riff: Dictionary) -> void:
	var riffs := all()
	var which := -1
	for i: int in riffs.size():
		if String(riffs[i].title) == String(riff.title):
			which = i
	if which >= 0:
		riffs[which] = riff
	else:
		if riffs.size() >= MOST:
			riffs.pop_front()
		riffs.append(riff)
		which = riffs.size() - 1
	choose(which)
	Lull.mark(self, "riff")
	var club := Lull.of(self)
	if club != null:
		club.tell(&"riff", {"title": riff.title})


## What the horns play for one note of a riff in one bar of the blues.
static func voices(riff: Dictionary, note: Array, bar: int) -> Dictionary[StringName, int]:
	var root := BARS[bar % BARS.size()]
	var sounds := LullDeskMusic.note_at(int(note[1]), KEY)
	if root == DIM: # Over the odd chord they all lean on its own notes.
		return LullDeskMusic.horns(LullDeskMusic.fit(sounds, KEY, 10), 10, false)
	return LullDeskMusic.horns(LullDeskMusic.fit(sounds, KEY, root), root, bool(riff.harmony))


func _process(_delta: float) -> void:
	var band := LullBand.of(self)
	var riff := current()
	if band == null or not band.playing or band.tune != TUNE or riff.is_empty():
		_hush(band)
		at = -1.0
		_last = -1.0
		return
	var beat := band.beat_now()
	for i: int in range(_held.size() - 1, -1, -1):
		if beat >= float(_held[i][0]) or beat < _last:
			band.let_go(_held[i][1], _held[i][2])
			_held.remove_at(i)
	var chorus := _chorus(band, beat)
	at = -1.0
	if not chorus.is_empty():
		var into := beat - float(chorus.from)
		at = fposmod(into, 16.0) * 2.0
		if _last >= 0.0 and beat > _last and beat - _last < 2.0:
			for note: Array in riff.notes:
				for turn: int in ceili(float(chorus.beats) / 16.0):
					var due := turn * 16.0 + LullDeskMusic.beat_of(float(note[0]))
					if due > _last - float(chorus.from) and due <= into and due < float(chorus.beats):
						_play(band, riff, note, turn * 4 + int(note[0]) / 8, beat, chorus)
	_last = beat


func _play(band: LullBand, riff: Dictionary, note: Array, bar: int, beat: float, chorus: Dictionary) -> void:
	var sounds := voices(riff, note, bar)
	var club := Lull.of(self)
	var hiding := club != null and club.hiding
	var force := (0.5 if chorus.solo != &"" else 0.8) * (QUIETLY if band.alone else 1.0)
	for part: StringName in sounds:
		if part == chorus.solo or not band.is_free(part) or hiding:
			continue
		band.sound_note(part, sounds[part], force)
		_held.append([beat + float(note[2]) * 0.5 * 0.86, part, sounds[part]])


func _hush(band: LullBand) -> void:
	for held: Array in _held:
		if band != null:
			band.let_go(held[1], held[2])
	_held.clear()


## The chorus going on if the riff belongs in it: when it began, how long it lasts, and who
## has the solo. The riff has a chorus of its own, and answers three of the solos.
func _chorus(band: LullBand, beat: float) -> Dictionary:
	var own := band.riff_now()
	if not own.is_empty():
		return own
	var section := band.section_now()
	if section.is_empty() or StringName(section.id) not in BEHIND or beat < int(section.bar) * 4.0:
		return {}
	return {"from": int(section.bar) * 4.0, "beats": int(section.bars) * 4.0, "solo": StringName(section.id)}


## Adds the riff on the stand to a record's takes, for the horns that the player didn't play.
func write_into(takes: Dictionary, band: LullBand) -> void:
	var riff := current()
	if riff.is_empty() or band == null:
		return
	for section: Dictionary in band.about(TUNE).sections:
		if String(section.id) != "riff":
			continue
		var from := int(section.bar) * 4.0
		for part: StringName in HORNS:
			if takes.has(String(part)):
				continue
			var made: Array = [[from, from + int(section.bars) * 4.0]]
			for turn: int in int(section.bars) / 4:
				for note: Array in riff.notes:
					made.append([from + turn * 16.0 + LullDeskMusic.beat_of(float(note[0])), voices(riff, note, turn * 4 + int(note[0]) / 8)[part], 0.8, float(note[2]) * 0.43])
			takes[String(part)] = made
