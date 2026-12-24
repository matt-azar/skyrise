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
const AHEAD := 0.12 # Beats a note may be late before it is left out.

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
			_stop(band, _held[i][1], _held[i][2])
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
	for part: StringName in sounds:
		if part == chorus.solo or not _is_free(band, part):
			continue
		_start(band, part, sounds[part], 0.5 if chorus.solo != &"" else 0.8)
		_held.append([beat + float(note[2]) * 0.5 * 0.86, part, sounds[part]])


func _hush(band: LullBand) -> void:
	for held: Array in _held:
		if band != null:
			_stop(band, held[1], held[2])
	_held.clear()


# --- What depends on how the band is made

## The chorus being played if the riff belongs in it: when it began, how long it lasts, and
## who plays a solo over it, if anyone.
func _chorus(_band: LullBand, _beat: float) -> Dictionary:
	return {}


## False for a part the player has taken over.
func _is_free(_band: LullBand, _part: StringName) -> bool:
	return true


func _start(band: LullBand, part: StringName, note: int, force: float) -> void:
	band.sound_note(part, note, force)


func _stop(band: LullBand, part: StringName, note: int) -> void:
	band.let_go(part, note)
