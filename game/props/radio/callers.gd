class_name RadioCallers
extends RefCounted
## Everyone who might call the station, and which of them have been heard.
##
## data/radio/callers.json holds the conversations. A call is a set of nodes: the
## caller `says` lines, then the player picks one of its `answers`, or it goes
## on `to` another node, or the caller hangs up. A line may depend on what is
## going on (`if`), and `after` lists what on the air makes someone call.

const FILE := "callers"
const LOG_LENGTH := 24
## Finished calls before line 4 lights by itself.
const FOUR_WAITS := 5
const FOUR := 3

var all: Array[Dictionary] = []
## Ids of callers heard to the end since everyone last had a turn.
var heard: Array[String] = []
## Newest last: {"line", "name", "place", "note"}.
var entries: Array[Dictionary] = []
## Things the player said that someone remembers, as voice line ids.
var remembered: Array[String] = []
var finished := 0
var four_calls := 0

var _last := ""


func _init() -> void:
	for caller: Dictionary in RadioAir.data(FILE).get("callers", []):
		all.append(caller)


func find(id: String) -> Dictionary:
	for caller: Dictionary in all:
		if caller.id == id:
			return caller
	return {}


## Who calls next, leaving out those already on a line. Someone moved by what is
## on the air (`topic`) comes first, then anyone not heard yet.
func next(topic: String, busy: Array[String]) -> Dictionary:
	var waiting: Array[Dictionary] = []
	var moved: Array[Dictionary] = []
	for caller: Dictionary in all:
		if caller.has("line") or caller.id in heard or caller.id in busy:
			continue
		waiting.append(caller)
		if topic in (caller.after as Array):
			moved.append(caller)
	if waiting.is_empty():
		return {}
	var from := moved if not moved.is_empty() else waiting
	if from.size() > 1: # Someone hung up on does not call straight back.
		from = from.filter(func(caller: Dictionary) -> bool: return caller.id != _last)
	return from.pick_random()


## Whoever is on line 4 this time.
func on_four() -> Dictionary:
	return find("ivy" if four_calls == 0 else "again")


func four_is_due() -> bool:
	return finished >= FOUR_WAITS * (four_calls + 1)


## Writes a call in the log. `whole` is true if they got to say goodbye.
func close(caller: Dictionary, line: int, note: String, whole: bool) -> void:
	_last = caller.id
	var words := note if whole else "Cut off. Will call back."
	entries.append({"line": line + 1, "name": caller.name, "place": caller.place, "note": words})
	if entries.size() > LOG_LENGTH:
		entries.pop_front()
	if line == FOUR:
		four_calls += 1
		return
	if not whole:
		return
	finished += 1
	if caller.id not in heard:
		heard.append(caller.id)
	if all.all(func(other: Dictionary) -> bool: return other.has("line") or other.id in heard):
		heard.clear()


func remember(echo: String) -> void:
	remembered.erase(echo)
	remembered.append(echo)


## What the topic of something aired is, for matching with `after`.
static func topic_of(kind: StringName, id: String) -> String:
	for word: String in ["weather", "anyone", "time"]:
		if word in id:
			return word
	return String(kind)


## The log as a document, newest call first.
func log_pages() -> Array:
	const EACH := 5
	var pages: Array = []
	var newest := entries.duplicate()
	newest.reverse()
	for start: int in range(0, maxi(newest.size(), 1), EACH):
		var page: Array = [{"title": "Call Log", "points": 44}, {"line": true}]
		for entry: Dictionary in newest.slice(start, start + EACH):
			page.append({"text": "Line %d.  %s, %s" % [entry.line, entry.name, String(entry.place).to_lower()], "points": 28})
			page.append({"hand": entry.note, "points": 38})
		if newest.is_empty():
			page.append({"text": "No calls yet tonight.", "points": 28})
		pages.append(page)
	return pages


func capture() -> Dictionary:
	return {"heard": heard, "entries": entries, "remembered": remembered, "finished": finished, "four": four_calls}


func restore(state: Dictionary) -> void:
	heard.assign(state.get("heard", []))
	entries.assign(state.get("entries", []))
	remembered.assign(state.get("remembered", []))
	finished = int(state.get("finished", 0))
	four_calls = int(state.get("four", 0))
	for entry: Dictionary in entries:
		entry.line = int(entry.line)
