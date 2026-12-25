class_name Office80Expedition
extends RefCounted
## THE TWENTY-SEVENTH FLOOR, the text adventure on the office's terminals.
##
## This is the game and its parser. It takes a line of typing and returns what
## to print, and knows nothing about screens. Rooms, things and most of the
## words are in data/office80/expedition.json.

const DATA := "res://data/office80/expedition.json"
const HELD := "you"
const NOWHERE := ""
const POLICY := "26-0417"
const BOX := "9-c-26"
const COMBINATION := ["10", "17", "86"]
const LAST_AISLE := 9
const TUBE_TURNS := 2

const DIRECTIONS := {
	"n": "n", "north": "n", "s": "s", "south": "s", "e": "e", "east": "e", "w": "w", "west": "w",
	"u": "u", "up": "u", "upstairs": "u", "d": "d", "down": "d", "downstairs": "d",
	"in": "in", "inside": "in", "out": "out", "outside": "out",
}
const LONG_WAYS := {"n": "north", "s": "south", "e": "east", "w": "west", "u": "up", "d": "down", "in": "in", "out": "out"}
const FILLER := ["the", "a", "an", "some", "my", "your", "please", "that", "this", "those", "these", "of"]
const PLACING := ["in", "into", "inside", "on", "onto", "to", "with", "using", "about", "from", "under", "at", "for", "by", "against", "behind", "over"]
const EVERYTHING := ["all", "everything"]

## What each verb may be called. Longer names are tried first.
const VERBS := {
	"go": "go|walk|run|head|proceed|travel|move to|go to|walk to|crawl",
	"enter": "enter|go in|go into|walk into|go through|get in|get into",
	"exit": "exit|leave|go out|get out|escape",
	"look": "look|l|look around|look about",
	"examine": "examine|x|look at|inspect|study|check|describe|watch|look over|stare at|see",
	"look in": "look in|look into|look inside|search|look through|rummage|rummage in|search through|go through",
	"look under": "look under|look beneath|look below|tip|tilt|lift|raise",
	"look behind": "look behind|swing",
	"read": "read|browse",
	"take": "take|get|pick up|grab|carry|steal|remove|hold|collect|acquire|pick|snatch|fetch|unhook",
	"drop": "drop|put down|set down|leave behind|discard|lay down",
	"put": "put|place|insert|set|stick|load|mount|install|hang|attach|fit|feed|stuff|add|lay|replace",
	"send": "send|mail|post|ship",
	"open": "open|pry|unseal|force",
	"close": "close|shut|slam",
	"unlock": "unlock",
	"lock": "lock",
	"turn on": "turn on|switch on|light|activate|start|power on",
	"turn off": "turn off|switch off|extinguish|deactivate|stop|douse",
	"turn": "turn|rotate|twist|spin|crank|wind",
	"push": "push|press|shove|poke|hit button|click",
	"pull": "pull|drag|tug|yank",
	"move": "move|shift|slide|roll",
	"dial": "dial|enter combination|spin dial to",
	"write": "write|scribble|fill out|fill in|jot",
	"sign": "sign|initial",
	"ask": "ask|question|inquire|ask for",
	"talk": "talk to|talk with|talk|speak to|speak with|speak|answer|call|phone|telephone|say hello to|greet|talk into|speak into|listen to operator",
	"tell": "tell|say|shout|yell|whisper|reply",
	"wear": "wear|put on|don|try on",
	"give": "give|hand|offer|deliver|return|show|bring|feed to|serve",
	"stand": "stand on|climb on|climb|get on|get onto|stand|climb onto|step on|hop on|climb up|scale",
	"get down": "get down|get off|climb down|step down|climb off|dismount",
	"sit": "sit|sit down|sit on|sit in|sit at",
	"fill": "fill|refill",
	"pour": "pour|empty",
	"stir": "stir|mix|sweeten",
	"eat": "eat|bite|taste|devour|lick",
	"drink": "drink|sip|swallow",
	"play": "play|listen to|replay|rewind",
	"listen": "listen|hear",
	"smell": "smell|sniff",
	"ring": "ring|ding|ring for",
	"print": "print|run",
	"type": "type|enter command",
	"look up": "look up|lookup|consult|find|locate|where is|where's|wheres",
	"touch": "touch|feel|tap|pat|stroke|rub|nudge",
	"knock": "knock|knock on|bang on|rap on",
	"attack": "attack|kill|hit|punch|kick|fight|stab|smash|break|destroy|murder|strangle|burn|cut|tear|rip",
	"throw": "throw|toss|hurl|lob|chuck",
	"jump": "jump|leap|hop|jump out",
	"sing": "sing|hum|whistle",
	"dance": "dance|twirl",
	"sleep": "sleep|nap|rest|lie down|doze",
	"pray": "pray|meditate|think|ponder|worry",
	"wake": "wake|wake up|disturb|startle",
	"kiss": "kiss|hug|embrace",
	"golf": "putt|golf|swing putter|practice",
	"clean": "clean|wash|wipe|mop|dust|sweep|water",
	"count": "count",
	"work": "work|type memo|file report",
	"use": "use|operate|try|employ",
	"wait": "wait|z",
	"inventory": "inventory|i|inv",
	"score": "score|points|rank",
	"hint": "hint|hints|clue|help me|hint please|give me a hint|stuck|i am stuck|i'm stuck",
	"help": "help|instructions|info|about|commands|how|what|?",
	"time": "time|what time is it|check time|check watch",
	"restart": "restart|start over|new game",
	"quit": "quit|q|bye|goodbye|stop playing|log off|logoff",
	"save": "save|save game|restore|load game",
	"undo": "undo|oops|take back",
	"again": "again|g",
	"hello": "hello|hi|hey|good evening",
	"thanks": "thanks|thank you|thank",
	"yes": "yes|y|ok|okay|sure",
	"no": "no|nope",
	"swear": "damn|hell|darn|curses|curse|shit|fuck|crap|fuck you|screw",
	"magic": "xyzzy|plugh|abracadabra|open sesame|plover|frotz",
	"who": "who|who am i|whoami|who are you|who is ivy|who is there",
	"where": "where|where am i",
	"why": "why",
	"insure": "insure|claim|file claim|underwrite",
}
## These take no time and can't be undone.
const FREE := ["inventory", "score", "hint", "help", "save", "undo", "quit", "restart", "time"]

static var _world: Dictionary = {}
static var _phrases: Dictionary[String, String] = {}

## What the story knows about the player: "name", as typed at the logon.
var context: Dictionary = {"name": "YOU"}
var room := ""
var turns := 0
var won := false
## True after the player asks to leave the game.
var wants_out := false

var _places: Dictionary[String, String] = {} # Where each thing is: a room, a thing, or HELD.
var _flags: Dictionary = {}
var _earned: Array[String] = []
var _visited: Array[String] = []
var _hinted: Dictionary = {}
var _it := ""
var _last_line := ""
var _commands := 0
var _question := "" # A command with a gap, waiting for "the brass one".
var _choices: Array[String] = []
var _asked_restart := false
var _before: Dictionary = {}
var _out: PackedStringArray = []
var _picks := 0 # Takes turns between answers that mean the same.
var _dobj_words := "" # The player's own words for the thing.


func _init() -> void:
	if _world.is_empty():
		_world = Building.read_json(DATA)
		for verb: String in VERBS:
			for phrase: String in String(VERBS[verb]).split("|"):
				if not _phrases.has(phrase):
					_phrases[phrase] = verb
	_reset()


## Begins a new game and returns its opening.
func start() -> String:
	_reset()
	_out.clear()
	_say(String(_world.title) + "\nA text adventure. (HELP explains.)")
	_say(_world.intro)
	_describe_room(true)
	return _printed()


## Where things stand, for somebody coming back.
func resume() -> String:
	_out.clear()
	_say("%s\nYour game was kept." % _world.title)
	if won:
		_say("You have finished the game. Type RESTART to play again.")
	else:
		_describe_room(true)
	return _printed()


func score() -> int:
	var total := 0
	for id: String in _earned:
		total += int(_world.awards[id])
	return total


func rank() -> String:
	var found := ""
	for step: Array in _world.ranks:
		if score() >= int(step[0]):
			found = step[1]
	return found


## Takes a line of typing and returns the answer.
func command(line: String) -> String:
	_out.clear()
	wants_out = false
	var clean := _clean(line)
	if clean.is_empty():
		_say("Type a command.")
		return _printed()
	if _asked_restart:
		_asked_restart = false
		if clean in ["y", "yes", "restart"]:
			return start()
		_say("The game goes on.")
		return _printed()
	var parts := _split(clean)
	if parts.is_empty():
		_say("Type a command.")
	for part: String in parts:
		_one(part)
		if won or wants_out or _asked_restart:
			break
	return _printed()


func capture() -> Dictionary:
	return {
		"room": room, "turns": turns, "won": won, "places": _places.duplicate(), "flags": _flags.duplicate(),
		"earned": _earned.duplicate(), "visited": _visited.duplicate(), "hinted": _hinted.duplicate(),
		"commands": _commands, "it": _it,
	}


## Accepts what `capture` gave, also after a trip through JSON. Anything
## damaged is ignored.
func restore(state: Dictionary) -> void:
	_reset()
	if not _world.rooms.has(state.get("room", "")):
		return
	room = state.room
	turns = int(state.get("turns", 0))
	won = bool(state.get("won", false))
	_commands = int(state.get("commands", 0))
	_it = String(state.get("it", ""))
	var places: Dictionary = state.get("places", {})
	for id: String in places:
		if _places.has(id):
			_places[id] = String(places[id])
	_flags = (state.get("flags", {}) as Dictionary).duplicate()
	_flags["aisle"] = int(_flags.get("aisle", 1))
	_flags["tube"] = int(_flags.get("tube", 0))
	for id: Variant in state.get("earned", []):
		if _world.awards.has(id) and String(id) not in _earned:
			_earned.append(String(id))
	for id: Variant in state.get("visited", []):
		_visited.append(String(id))
	_hinted = (state.get("hinted", {}) as Dictionary).duplicate()


func _reset() -> void:
	room = _world.start
	turns = 0
	won = false
	_commands = 0
	_places.clear()
	for id: String in _world.objects:
		_places[id] = _world.objects[id].get("in", NOWHERE)
	_flags = {"aisle": 1, "tube": 0}
	_earned.clear()
	_visited.clear()
	_hinted.clear()
	_before = {}
	_it = ""
	_question = ""
	_asked_restart = false


# Reading what was typed

func _clean(line: String) -> String:
	var clean := ""
	for letter: String in line.to_lower().left(300).replace("\t", " "):
		if letter in ".;!":
			clean += " . "
		elif letter == ",":
			clean += " and "
		elif letter == "?":
			clean += " ? " if clean.strip_edges().is_empty() else " "
		elif letter in "\"()[]{}<>*_=+|\\/~`^%$#@":
			clean += " "
		else:
			clean += letter
	while clean.contains("  "):
		clean = clean.replace("  ", " ")
	return clean.strip_edges()


## Cuts a line into commands at periods, "then", and any "and" before a verb.
func _split(clean: String) -> PackedStringArray:
	var found := PackedStringArray()
	for sentence: String in (" " + clean + " ").replace(" and then ", " . ").replace(" then ", " . ").split(" . ", false):
		var words := sentence.strip_edges().split(" ", false)
		var part := PackedStringArray()
		for i: int in words.size():
			if words[i] == "and" and i + 1 < words.size() and not part.is_empty() and _starts_command(words.slice(i + 1)):
				found.append(" ".join(part))
				part = PackedStringArray()
			else:
				part.append(words[i])
		if not part.is_empty():
			found.append(" ".join(part))
	return found


func _starts_command(words: PackedStringArray) -> bool:
	if words[0] == "and":
		return false
	var phrase := words.slice(0, words.find("and") if words.has("and") else words.size())
	if not _matches(phrase, _scope()).is_empty(): # "take pen and light"
		return false
	return _verb_length(words) > 0 or DIRECTIONS.has(words[0])


func _verb_length(words: PackedStringArray) -> int:
	for length: int in range(mini(5, words.size()), 0, -1):
		if _phrases.has(" ".join(words.slice(0, length))):
			return length
	return 0


func _one(line: String) -> void:
	var words := line.split(" ", false)
	while not words.is_empty() and (words[0] in ["please", "now", "then", "and", "just"] or (words[0] == "i" and words.size() > 1)):
		words.remove_at(0)
	if words.is_empty():
		_say("Type a command.")
		return
	if not _question.is_empty():
		var gap := _question
		var choices := _choices
		_question = ""
		_choices = []
		var named := _matches(words, choices if not choices.is_empty() else _scope())
		if not named.is_empty() or (_verb_length(words) == 0 and not DIRECTIONS.has(words[0]) and choices.is_empty()):
			words = (gap % " ".join(words)).split(" ", false)
	var text := " ".join(words)
	if text in ["again", "g"]:
		if _last_line.is_empty():
			_say("There is nothing to repeat.")
			return
		text = _last_line
		words = text.split(" ", false)
	_commands += 1
	if _verb_length(words) > 0 and _phrases[" ".join(words.slice(0, _verb_length(words)))] == "undo":
		_undo()
		return
	var kept := capture()
	var was_turns := turns
	_last_line = text
	_run(words)
	if turns != was_turns:
		_before = kept


func _run(words: PackedStringArray) -> void:
	if DIRECTIONS.has(words[0]) and words.size() == 1:
		_go(DIRECTIONS[words[0]])
		return
	var length := _verb_length(words)
	if length == 0:
		_not_understood(words)
		return
	var verb := _phrases[" ".join(words.slice(0, length))]
	var typed := " ".join(words.slice(0, length))
	var rest := words.slice(length)
	# "turn the flashlight on", "pick it up", "put coffee down"
	if rest.size() >= 1 and rest[-1] in ["on", "off", "up", "down", "out", "over"]:
		var joined := typed + " " + rest[-1]
		if _phrases.has(joined):
			verb = _phrases[joined]
			typed = joined
			rest = rest.slice(0, -1)
	if verb == "go" or (verb == "stand" and typed.begins_with("climb")) or (verb in ["enter", "exit", "take", "move"] and rest.size() == 1):
		var way := PackedStringArray()
		for word: String in rest:
			if word not in FILLER and word != "to":
				way.append(word)
		if way.size() == 1 and DIRECTIONS.has(way[0]):
			_go(DIRECTIONS[way[0]])
			return
	_act(verb, typed, rest)


func _act(verb: String, typed: String, rest: PackedStringArray) -> void:
	# Split what follows into a thing, a joining word and another thing.
	var first := PackedStringArray()
	var second := PackedStringArray()
	var joiner := ""
	var i := 0
	while i < rest.size():
		if joiner.is_empty() and rest[i] in ["out", "off"] and i + 1 < rest.size():
			joiner = "from"
			if rest[i + 1] in ["of", "from"]:
				i += 1
		elif joiner.is_empty() and rest[i] in PLACING:
			joiner = {"into": "in", "inside": "in", "onto": "on", "using": "with"}.get(rest[i], rest[i])
		elif joiner.is_empty():
			first.append(rest[i])
		else:
			second.append(rest[i])
		i += 1
	first = _bare(first)
	second = _bare(second)
	if verb in FREE:
		_free(verb)
		return
	if verb == "wait":
		_say(_pick(["You wait for a minute.", "Time passes.", "A minute goes by."]))
		_tick()
		return
	if verb == "look":
		if first.is_empty() and second.is_empty():
			_describe_room(true)
			_tick()
			return
		first = second if first.is_empty() else first
		if first.size() == 1 and DIRECTIONS.has(first[0]):
			_say("You see nothing new that way.")
			return
		verb = "examine"
	if verb == "who" and rest.has("ivy") or typed == "who is ivy":
		_say("Ivy is the temp who works the switchboard this evening.")
		return
	# Verbs that take words, not things.
	var tail := " ".join(rest)
	match verb:
		"ask":
			_ask(first, second, joiner, typed)
			return
		"tell":
			_tell(first, second, tail)
			return
		"look up":
			_look_up(first, second, tail)
			return
		"type":
			_type(first)
			return
		"dial":
			_dial(rest)
			return
		"write":
			_write(first, second, joiner)
			return
	if verb == "turn" and _wants_combination(first, second):
		_dial(rest)
		return
	if verb == "open" and joiner == "with" and _digits(" ".join(second)).size() >= 3:
		_dial(second)
		return
	if verb == "push" and room == "car":
		_say("There are buttons for every floor up to 26. The doors have to stay open until you come back.")
		_tick()
		return
	if verb == "talk" and first.is_empty():
		first = second
		second = PackedStringArray()
	if first.is_empty() and not second.is_empty() and verb not in ["put", "give"]:
		first = second # "sit on chair", "knock at door"
		second = PackedStringArray()
		joiner = ""
	if _needs_nothing(verb) and first.is_empty():
		_bare_verb(verb)
		return
	if verb in ["go", "enter"]:
		for way: String in _world.rooms[room].exits:
			var next: Dictionary = _world.rooms[_world.rooms[room].exits[way]]
			var there := String(next.name) + " " + String(next.get("also", ""))
			if " ".join(first) in there.to_lower().replace("the ", ""):
				_go(way)
				return
	if first.is_empty():
		first = _obvious(verb)
	if first.is_empty():
		_say("What do you want to %s?" % typed)
		_question = typed + " %s" + (" " + joiner + " " + " ".join(second) if not second.is_empty() else "")
		return
	_dobj_words = " ".join(first)
	var other := ""
	if not second.is_empty():
		other = _resolve(second, verb, "%s %s %s %%s" % [typed, _dobj_words, joiner], true)
		if other.is_empty():
			return
	var things := _things(first, verb, typed + " %s" + ("" if joiner.is_empty() else " " + joiner + " " + " ".join(second)), other)
	if things.is_empty():
		return
	var first_line := _out.size()
	for id: String in things:
		var mark := _out.size()
		_it = id if not things.size() > 1 else _it
		_do(verb, id, joiner, other)
		if things.size() > 1 and _out.size() > mark:
			_out[mark] = "%s: %s" % [_name(id).left(1).to_upper() + _name(id).substr(1), _out[mark]]
	if things.size() > 1: # One short line for each.
		var told := "\n".join(_out.slice(first_line))
		_out.resize(first_line)
		_say(told)
	_tick()


func _bare(words: PackedStringArray) -> PackedStringArray:
	var kept := PackedStringArray()
	for word: String in words:
		if word not in FILLER:
			kept.append(word)
	return kept


## The list of things a phrase means. Says why if there are none.
func _things(words: PackedStringArray, verb: String, gap: String, other: String) -> Array[String]:
	var found: Array[String] = []
	if words[0] in EVERYTHING:
		if verb not in ["take", "drop", "put"]:
			_say("One thing at a time, please.")
			return found
		var but := PackedStringArray()
		for skip: String in ["except", "but"]:
			if skip in words:
				but = words.slice(words.find(skip) + 1)
		var left_out := _matches(but, _scope()) if not but.is_empty() else ([] as Array[String])
		for id: String in _scope():
			var mine := _places[id] == HELD
			if not _thing(id).get("take", false) or id in left_out or id == other:
				continue
			if verb == "take" and (mine or not _reachable(id) or _inside_held(id) or (not other.is_empty() and _places[id] != other)):
				continue
			if verb != "take" and not mine:
				continue
			if id == "paper" and _places[id] == "printer":
				continue
			found.append(id)
		if found.is_empty():
			_say("There is nothing here that you can take." if verb == "take" else "You are carrying nothing.")
		return found
	for part: String in " ".join(words).split(" and ", false):
		var id := _resolve(part.split(" ", false), verb, gap)
		if id.is_empty():
			return []
		if id not in found:
			found.append(id)
	return found


## Finds the one thing a phrase means, or asks, or says it isn't here.
func _resolve(words: PackedStringArray, verb: String, gap: String, is_second := false) -> String:
	if words.size() == 1 and words[0] in ["it", "them", "him", "one"]:
		if not _it.is_empty() and _it in _scope():
			return _it
		_say("I am not sure what you mean by '%s'." % words[0])
		return ""
	if words.size() == 1 and words[0] in ["me", "myself", "self", "you", "yourself"]:
		_say("You are {name}.")
		return ""
	var found := _matches(words, _scope())
	if found.size() > 1:
		found = _prefer(found, verb, is_second)
	if found.size() == 1:
		return found[0]
	if found.size() > 1:
		var names := PackedStringArray()
		for id: String in found:
			names.append(_the(id))
		_say("Which do you mean, %s?" % _list(names, "or"))
		_question = gap
		_choices = found
		# The answer may be only "brass", so keep the noun: "take brass key".
		if gap.count("%s") == 1:
			_question = gap.replace("%s", "%s " + " ".join(words))
		return ""
	if not _lit():
		_say("It is too dark to see that.")
	elif not _matches(words, _all_ids()).is_empty():
		_say("You see no %s here." % " ".join(words))
	else:
		_say(_pick([
			"You see no %s here.",
			"There is no %s here.",
			"You can't see any '%s'.",
		]) % " ".join(words).left(30))
	return ""


func _all_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(_places.keys())
	return ids


## Which things a phrase could name. A match on the noun beats one that is only
## on the describing words.
func _matches(words: PackedStringArray, among: Array[String]) -> Array[String]:
	var by_noun: Array[String] = []
	var by_word: Array[String] = []
	if words.is_empty():
		return by_noun
	words = _bare(words)
	if words.is_empty():
		return by_noun
	for id: String in among:
		var nouns := String(_thing(id).words).split(" ")
		var others := String(_thing(id).get("adj", "")).split(" ")
		var fits := true
		for word: String in words:
			fits = fits and (word in nouns or word in others)
		if fits and words[-1] in nouns:
			by_noun.append(id)
		elif fits:
			by_word.append(id)
	return by_noun if not by_noun.is_empty() else by_word


## Narrows a choice down to what the verb could sensibly mean.
func _prefer(found: Array[String], verb: String, is_second: bool) -> Array[String]:
	var tests: Array[Callable] = []
	if is_second:
		tests.append(func(id: String) -> bool: return _thing(id).has("box") or _thing(id).has("shelf") or _thing(id).has("person") or id.contains("key") or id in ["pen", "pencil"])
	else:
		match verb:
			"take":
				tests.append(func(id: String) -> bool: return _thing(id).get("take", false) and _places[id] != HELD)
			"drop", "put", "give", "send", "throw":
				tests.append(func(id: String) -> bool: return _places[id] == HELD)
				tests.append(func(id: String) -> bool: return _thing(id).get("take", false))
			"open", "close", "unlock":
				tests.append(func(id: String) -> bool: return _thing(id).has("lid") or id.begins_with("door"))
	for test: Callable in tests:
		var left := found.filter(test)
		if not left.is_empty():
			found.assign(left)
		if found.size() == 1:
			break
	return found


## What a verb without a thing must mean here, if that is plain.
func _obvious(verb: String) -> PackedStringArray:
	var guess: String = {
		"sign": "file", "ring": "bell", "fill": "mug", "stir": "mug", "play": "dictation machine", "wear": "headset",
		"read": "", "open": "", "stand": "chair", "sit": "chair", "print": "PRINT button", "talk": "operator",
	}.get(verb, "")
	var words := guess.to_lower().split(" ", false)
	if not words.is_empty() and _matches(words, _scope()).size() == 1:
		return words
	return PackedStringArray()


func _not_understood(words: PackedStringArray) -> void:
	if not _matches(words, _scope()).is_empty():
		_say("What do you want to do with the %s? Start with a verb." % " ".join(_bare(words)))
	elif _digits(" ".join(words)).size() == 3 and room == "brandt":
		_dial(words)
	else:
		_say(_pick([
			"I don't know how to '%s'.",
			"I don't know the word '%s'.",
		]) % words[0].left(24))


# What there is

func _thing(id: String) -> Dictionary:
	return _world.objects[id]


func _name(id: String) -> String:
	return _thing(id).name


func _the(id: String) -> String:
	return _name(id) if _thing(id).get("a", "a") == "" else "the " + _name(id)


func _a(id: String) -> String:
	var article := String(_thing(id).get("a", "a"))
	var called := (article + " " + _name(id)).strip_edges()
	if id == "mug" and _flags.get("coffee", false):
		called = "a mug of coffee"
	elif id == "flashlight" and _flags.get("light", false):
		called += " (lit)"
	elif id == "slip" and _flags.has("slip"):
		called += " (filled in)"
	elif id == "file" and _flags.get("signed", false):
		called += " (signed)"
	return called


func _list(names: PackedStringArray, last := "and") -> String:
	if names.size() < 2:
		return "".join(names)
	return "%s %s %s" % [", ".join(names.slice(0, -1)), last, names[-1]]


func _lit() -> bool:
	return not _world.rooms[room].get("dark", false) or (_flags.get("light", false) and _is_near("flashlight"))


func _is_near(id: String) -> bool:
	var at := _places[id]
	for step: int in 6:
		if at == HELD or at == room or room in _thing(id).get("also", []):
			return true
		if not _places.has(at):
			return false
		if _thing(at).get("lid", false) and not _flags.get("open_" + at, false):
			return false
		at = _places[at]
	return false


func _inside_held(id: String) -> bool:
	return _places.has(_places[id]) and _places[_places[id]] == HELD


## Everything that can be talked about here. In the dark, only what is held.
func _scope() -> Array[String]:
	var found: Array[String] = []
	for id: String in _places:
		if _is_near(id) and (_lit() or id == "flashlight" or _places[id] == HELD or _inside_held(id)):
			found.append(id)
	return found


func _reachable(id: String) -> bool:
	return _places[id] != "clock" or _flags.get("on_chair", false)


func _contents(id: String) -> PackedStringArray:
	var names := PackedStringArray()
	for inner: String in _places:
		if _places[inner] == id:
			names.append(_a(inner))
	return names


func _is_open(id: String) -> bool:
	return not _thing(id).get("lid", false) or _flags.get("open_" + id, false)


func _has(id: String) -> bool:
	return _places[id] == HELD


# Saying things

func _say(text: String) -> void:
	_out.append(text)


func _printed() -> String:
	var text := "\n\n".join(_out)
	return text.replace("{name}", String(context.get("name", "YOU")))


func _pick(answers: Array) -> String:
	_picks += 1
	return answers[_picks % answers.size()]


func _describe_room(full: bool) -> void:
	if not _lit():
		_say("Darkness\nIt is too dark to see. You need a light.")
		return
	var place: Dictionary = _world.rooms[room]
	var text := String(place.name)
	if room == "aisle":
		text = String(_world.aisles[int(_flags.aisle) - 1]) + " The stacks are south."
		text = "Aisle %s\n%s" % [["One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight"][int(_flags.aisle) - 1], text]
	elif full or room not in _visited:
		text += "\n" + String(place.text)
	if room == "pool" and _flags.get("on_chair", false):
		text += " You are standing on the chair."
	_say(text)
	if room not in _visited:
		_visited.append(room)
	var loose := PackedStringArray()
	for id: String in _places:
		var thing := _thing(id)
		if _places[id] == room and thing.get("take", false):
			if thing.has("first") and not _flags.has("moved_" + id):
				_say(thing.first)
			else:
				loose.append(_a(id))
		elif _places[id] == room and (thing.has("shelf") or (thing.has("box") and _is_open(id))) and id not in ["clock", "ninebox"]:
			var inside := _contents(id)
			if not inside.is_empty():
				_say("%s %s: %s." % ["On" if thing.has("shelf") else "In", _the(id), _list(inside)])
	if not loose.is_empty():
		_say("You can also see %s here." % _list(loose))
	if room == "stacks":
		_say("Aisle %d stands open to the north." % int(_flags.aisle))
	elif room == "hall" and _flags.get("buzzed", false):
		_say("The steel door is open.")


func _earn(id: String) -> void:
	if id in _earned:
		return
	_earned.append(id)
	_say("[Your score has gone up by %d. It is now %d.]" % [int(_world.awards[id]), score()])


# Time

func _tick() -> void:
	turns += 1
	if int(_flags.tube) > 0:
		_flags["tube"] = int(_flags.tube) - 1
		if int(_flags.tube) == 0:
			_tube_returns()


func _tube_returns() -> void:
	_places["canister"] = "tube"
	var asked := String(_flags.get("slip", ""))
	_flags.erase("slip")
	if asked == POLICY and _places["crank"] == NOWHERE:
		_places["crank"] = "canister"
	_flags["reply"] = asked
	if room == "reception":
		_say("The canister has come back down the tube. There is something heavy in it." if asked == POLICY and _places["crank"] == "canister" \
				else "The canister has come back down the tube with the slip in it.")
	else:
		_say("You hear a canister land in the tube at reception.")


func _undo() -> void:
	if _before.is_empty():
		_say("There is nothing to undo.")
		return
	var spent := _commands
	restore(_before)
	_commands = spent
	_before = {}
	_say("That did not happen.")
	_describe_room(false)


func _free(verb: String) -> void:
	match verb:
		"inventory":
			var mine := _contents(HELD)
			if mine.is_empty():
				_say("You are carrying nothing.")
				return
			var lines := PackedStringArray(["You are carrying:"])
			for id: String in _places:
				if _places[id] == HELD:
					var inside := _contents(id)
					lines.append("  " + _a(id) + (", holding " + _list(inside) if not inside.is_empty() else ""))
			_say("\n".join(lines))
		"score":
			_say("You have %d of 100 points, in %d turns. That makes you: %s." % [score(), turns, rank()])
		"help":
			_say("Type short orders, such as OPEN DRAWER, TAKE ALL or PUT SLIP IN CANISTER.")
			_say("Go places with N, S, E, W, U and D. L looks around, X looks at a thing, I lists what you have, and Z waits. ASK OPERATOR ABOUT anything. AGAIN repeats and UNDO takes back.")
			_say("HINT gives a small hint, then a larger one. SCORE shows your points, RESTART starts again and QUIT leaves. The game is saved as you play. You can't lose.")
		"hint":
			_hint()
		"time":
			_say("It is about half past nine.")
		"save":
			_say("The game is saved as you play.")
		"restart":
			_say("Start again from the elevator? (Y or N)")
			_asked_restart = true
		"quit":
			_say("Your place is kept.")
			wants_out = true


func _hint() -> void:
	for puzzle: Array in _world.hints:
		if puzzle[0] in _earned:
			continue
		var step := int(_hinted.get(puzzle[0], 0))
		_hinted[puzzle[0]] = mini(step + 1, puzzle.size() - 2)
		_say(puzzle[step + 1])
		if step + 2 < puzzle.size():
			_say("(HINT again for more.)")
		return
	_say("There are no more hints.")


# Going places

func _go(way: String) -> void:
	var exits: Dictionary = _world.rooms[room].exits
	if way == "d" and _flags.get("on_chair", false):
		_flags["on_chair"] = false
		_say("You climb down.")
		_tick()
		return
	var refusals: Dictionary = _world.rooms[room].get("no", {})
	if not exits.has(way):
		_say(refusals.get(way, "") if refusals.has(way) and _lit() else _pick([
			"There is no way to go %s from here." % LONG_WAYS[way],
			"You can't go %s from here." % LONG_WAYS[way],
			"You can't go that way.",
		]))
		return
	var to: String = exits[way]
	if room == "pool" and to == "brandt" and not _flags.get("office", false):
		if _has("smallkey"):
			_open_office()
		else:
			_say("Mr. Brandt's door is locked.")
			return
	if room == "hall" and to == "stairs26" and not _flags.get("buzzed", false):
		_say("The steel door has no handle and a red light is on. The sign says: AFTER HOURS, ASK THE OPERATOR.")
		return
	if room == "stairs27" and to == "counter" and not _flags.get("archive", false) and _lit():
		if _has("archivekey"):
			_open_archive()
		else:
			_say("The green door is locked. It has a large brass keyhole.")
			return
	if to == "aisle" and int(_flags.aisle) == LAST_AISLE:
		to = "nine"
	if not _lit() and _world.rooms[to].get("dark", false):
		_say("It is too dark to go on. You turn back. You will need a light.")
		_tick()
		return
	_flags["on_chair"] = false
	room = to
	_describe_room(false)
	if room == "stairs27":
		_earn("stairs")
	_tick()


func _open_office() -> void:
	_flags["office"] = true
	_say("The small key turns and the door opens.")
	_earn("office")


func _open_archive() -> void:
	_flags["archive"] = true
	_say("The brass key turns. The green door opens.")
	_earn("archive")


# Doing things to things

func _needs_nothing(verb: String) -> bool:
	return verb in ["enter", "exit", "talk", "sit", "stand", "get down", "listen", "smell", "knock", "jump", "sing", "dance", "sleep", "pray",
			"wake", "golf", "clean", "count", "work", "hello", "thanks", "yes", "no", "swear", "magic", "who", "where", "why", "insure", "go"] \
			and not (verb in ["sit", "stand"] and room == "pool") and not (verb == "talk" and room == "reception")


func _bare_verb(verb: String) -> void:
	match verb:
		"go":
			_say("Which way?")
			return
		"enter":
			_go("in")
			return
		"exit":
			_go("out" if _world.rooms[room].exits.has("out") else (_world.rooms[room].exits as Dictionary).keys()[0])
			return
		"get down":
			if _flags.get("on_chair", false):
				_go("d")
			else:
				_say("You are on the floor already.")
			return
		"listen":
			_say({
				"reception": "The switchboard hums.",
				"computer": "You hear fans, and the tape drive.",
				"end": "Walt is typing with two fingers.",
			}.get(room, "You hear the ventilation."))
		"smell":
			_say("It smells of coffee." if room == "kitchen" else "It smells of carbon paper and carpet.")
		"stand":
			_say("You are standing already.")
		"sit":
			_say("You sit down for a moment and get up again.")
		"talk":
			_talk_here()
		"hello":
			if room == "reception":
				_say("\"Good evening,\" the operator says.")
			else:
				_say("Hello.")
		"jump":
			_say("You jump and land in the same place.")
		"sing":
			_say("You sing a few lines.")
		"dance":
			_say("You dance for a minute.")
		"sleep":
			_say("You close your eyes for a minute. Walt is waiting.")
		"pray":
			_say("You think it over.")
		"wake":
			_say("You are awake.")
		"golf":
			if room == "brandt" and _has("putter"):
				_flags["putts"] = int(_flags.get("putts", 0)) + 1
				_say("You putt. The ball rolls past the cup." if int(_flags.putts) % 2 == 1 else "You putt. It goes in.")
			else:
				_say("You need a putter and somewhere to putt.")
		"clean":
			_say("It is clean enough.")
		"count":
			_say("You count to ten.")
		"work":
			_say("You have work to do: the file, on 27.")
		"thanks":
			_say("You are welcome.")
		"yes":
			_say("Good.")
		"no":
			_say("All right.")
		"swear":
			_say("Please don't swear. There is a memo about it.")
		"magic":
			_say("Nothing happens.")
		"who":
			_say("You are {name}.")
		"where":
			_describe_room(true)
		"why":
			_say("Policy 26-0417 has to be signed tonight.")
		"insure":
			_say("You have company insurance already.")
		"knock":
			_say("You knock. Nobody answers.")
	_tick()


func _do(verb: String, id: String, joiner: String, other: String) -> void:
	match verb:
		"examine", "read":
			_examine(id, verb == "read")
		"look in":
			_look_in(id)
		"look under", "look behind":
			_look_beyond(id, verb)
		"take":
			_take(id, other)
		"drop":
			_drop(id)
		"put", "send", "throw":
			if verb == "send" and other.is_empty():
				other = "tube" if room == "reception" else ""
			if other.is_empty():
				if verb == "put":
					_say("Put %s where?" % _the(id))
					_question = "put %s in %%s" % _name(id)
				elif not _has(id):
					_say("You would have to be holding it.")
				else:
					_places[id] = room
					_flags["moved_" + id] = true
					_say("You throw %s. It lands on the floor." % _the(id) if verb == "throw" else "There is nothing here to send it with.")
			else:
				_put(id, joiner, other)
		"open":
			_open(id, other)
		"close":
			_close(id)
		"unlock":
			_unlock(id, other)
		"lock":
			_say("There is no need to lock it.")
		"turn on":
			_turn_on(id)
		"turn off":
			_turn_off(id)
		"turn", "push", "pull", "move":
			_shift(verb, id, joiner, other)
		"sign":
			_sign(id, other)
		"wear", "talk":
			if id in ["switchboard", "operator", "person"]:
				_talk_here()
			elif verb == "wear":
				_say("You can't wear that.")
			else:
				_say("There is no answer from %s." % _the(id))
		"give":
			if other.is_empty():
				_say("Give %s to whom?" % _the(id))
				_question = "give %s to %%s" % _name(id)
			elif other in ["operator", "switchboard"]:
				_put(id, "on", "switchboard")
			elif other == "person":
				_put(id, "on", "enddesk")
			elif _thing(id).has("person"): # "give person file"
				_do("give", other, "to", id)
			elif other == "tube" or other == "enddesk" or other == "ninebox":
				_put(id, "in", other)
			else:
				_say("%s does not want it." % _the(other).capitalize())
		"stand", "sit":
			if id == "chair":
				if verb == "sit":
					_say("You sit down on the chair and get up again.")
				else:
					_flags["on_chair"] = true
					_say("You climb onto the wheeled chair. You can reach the clock from here.")
			elif id == "steps" or id == "door_stairs":
				_go("u" if _world.rooms[room].exits.has("u") else "d")
			elif id == "person" or id == "enddesk":
				_say("Walt is sitting there.")
			else:
				_say("You can't stand on that.")
		"get down":
			_go("d") if _flags.get("on_chair", false) else _say("You are not on it.")
		"enter", "go":
			if id == "door_brandt" and room == "pool":
				_go("s")
			elif id in ["door_stairs", "steps"]:
				_go("u")
			elif id == "door_archive":
				_go("n")
			else:
				_say("That is not somewhere you can go.")
		"exit":
			_go("out" if _world.rooms[room].exits.has("out") else "s")
		"fill", "pour", "stir":
			_coffee(verb, id, other)
		"eat":
			_eat(id)
		"drink":
			if id == "mug" and _flags.get("coffee", false):
				_say("You take a sip. It is hot.")
			elif id == "pot":
				_say("You need a mug.")
			else:
				_say("You can't drink that.")
		"play", "listen":
			if id == "dictation":
				_say("Mr. Brandt's voice: \"Dolores, a letter to the auditors, please. The original of 26-0417 is with Walt in the archive, and it has to be signed again by midnight on Friday. New paragraph.\"")
			elif id in ["operator", "switchboard"]:
				_say("She is waiting for you to ask something.")
			else:
				_say("It makes no sound.")
		"ring":
			_say("The bell rings. Walt is too far back to hear it." if id == "bell" else "It does not ring.")
		"print":
			_print()
		"touch":
			if id == "person":
				_say("Walt looks up. \"Have you got the file?\"")
			else:
				_say("You touch %s. Nothing happens." % _a(id))
		"knock":
			_say("You knock. Nobody answers." if id.begins_with("door") else "You knock on it.")
		"attack":
			if id == "person":
				_say("No.")
			elif id == "operator":
				_say("\"There's no need for that,\" she says.")
			else:
				_say("You decide not to break it.")
		"kiss":
			_say("You decide not to.")
		"wake":
			_say("He is awake." if id == "person" else "It isn't asleep.")
		"clean":
			_say("You give it a wipe." if id != "plant" else "The soil is damp already.")
		"golf":
			_bare_verb("golf")
		"count":
			_say("You count them once.")
		"smell":
			_say("It smells of carbon paper." if id != "pot" and id != "mug" else "It smells of coffee.")
		"jump":
			_say("You decide against it.")
		"use":
			_use(id, joiner, other)
		"insure":
			_say("It is insured already.")
		_:
			_say("Nothing comes of it.")


func _examine(id: String, reading: bool) -> void:
	var text := String(_thing(id).text)
	match id:
		"switchboard":
			if _flags.get("served", false):
				text += " There is an empty mug beside her."
		"flashlight":
			text += " It is lit." if _flags.get("light", false) else (" It is off." if _places["batteries"] == "flashlight" else " There are no batteries in it.")
		"clock":
			text += " A small door in it stands open." if _places["batteries"] != "clock" else " You can see two batteries in the back of it."
			if _flags.get("on_chair", false):
				text = text.replace(" You could not reach it from the floor.", "")
		"slip":
			if _flags.has("slip"):
				text = "A request slip. It says: %s." % String(_flags.slip).to_upper()
			elif _flags.has("reply"):
				text = "Your slip has come back. The archive has stamped it RECEIVED."
				if String(_flags.reply) == POLICY:
					text += " Below, in pencil: Handle enclosed. - W.P."
		"mug":
			if _flags.get("coffee", false):
				text += " It is full of hot coffee%s." % (", with two sugars" if _flags.get("sugared", false) else ", black")
		"terminal":
			if room == "end":
				text = "Walt is typing a list of box numbers."
			else:
				text = "The screen says: TESSERA/VS 4.2. TO READ A TAPE, MOUNT IT ON THE DRIVE."
		"printout":
			text = _flags.get("printed", "It is blank.")
		"carriage":
			text = "A brass plate runs from 1 to 8. Its pointer is %s." % ("past the 8" if int(_flags.aisle) == LAST_AISLE else "at %d" % int(_flags.aisle))
			text += " The crank handle is in its socket." if _places["crank"] == "carriage" else " There is an empty socket for a handle."
		"ninebox":
			if _flags.get("open_ninebox", false):
				text = "Box 9-C-26, open."
				text += " There is one file in it." if _places["file"] == "ninebox" else " It is empty."
			elif _flags.get("known", false):
				text += " You can see 9-C-26 on the shelf in front of you."
		"file":
			text = "POLICY 26-0417. INSURED: The Vesper Building. BENEFICIARY: The persons present. Below is a column of dates and signatures that begins in 1926. The last line is dated October 17, 1986."
			text += " It is signed: {name}." if _flags.get("signed", false) else " It has not been signed."
		"door_brandt":
			if _flags.get("office", false):
				text += " It is open."
		"door_stairs":
			if _flags.get("buzzed", false):
				text = "The light is green and the door is open. The stairs go up."
		"painting":
			if _places["safe"] == "brandt":
				text = "It has been swung aside on its hinges, away from the wall safe."
	_say(text)
	if reading and id in ["pencil", "mop", "chair", "sink"]:
		_say("There is nothing to read on it.")
	if (_thing(id).has("shelf") or (_thing(id).has("box") and _is_open(id))) and id not in ["clock", "flashlight", "mug", "carriage", "ninebox"]:
		var inside := _contents(id)
		if not inside.is_empty():
			_say("%s it: %s." % ["On" if _thing(id).has("shelf") else "In", _list(inside)])
	elif _thing(id).get("lid", false) and not _is_open(id) and id != "ninebox":
		_say("It is closed.")


func _look_in(id: String) -> void:
	if id == "coats":
		_say("You find a train ticket and a pair of gloves, and put them back.")
	elif id == "ninebox" and not _is_open(id):
		_open(id, "")
	elif _thing(id).has("box") or _thing(id).has("shelf"):
		if not _is_open(id):
			_open(id, "")
			return
		var inside := _contents(id)
		if id == "mug" and _flags.get("coffee", false):
			inside = ["coffee"]
		_say("There is nothing in %s." % _the(id) if inside.is_empty() else "You find %s." % _list(inside))
	else:
		_examine(id, false)


func _look_beyond(id: String, verb: String) -> void:
	if id == "typewriter" and _places["smallkey"] == NOWHERE:
		_places["smallkey"] = "pool"
		_say("You tip the typewriter back. There is a small steel key under it.")
		_it = "smallkey"
	elif id == "painting":
		_move_painting()
	elif id == "person":
		_say("You lean over. Walt is typing a list.")
	elif id == "model":
		_say("There is nothing under it.")
	elif _thing(id).get("take", false):
		_say("There is nothing there.")
	else:
		_say("There is nothing %s it." % ("behind" if verb == "look behind" else "under"))


func _move_painting() -> void:
	if _places["safe"] == "brandt":
		_say("It has already been moved aside. You can see the safe.")
		return
	_places["safe"] = "brandt"
	_say("The painting swings out on its hinges. Behind it is a small gray safe with a dial.")
	_it = "safe"


func _take(id: String, from: String) -> void:
	var thing := _thing(id)
	if _has(id):
		_say("You already have %s." % ("them" if thing.get("a", "") == "some" else "it"))
	elif id == "chairs" or not thing.get("take", false):
		_say(thing.get("fixed", "You can't take that."))
	elif not from.is_empty() and _places[id] != from:
		_say("%s isn't there." % _the(id).capitalize())
	elif not _reachable(id):
		_say("The clock is out of reach. You need something to stand on.")
	elif id == "paper" and _places[id] == "printer":
		_say("The paper is in the printer. Leave it there.")
	elif id == "sugar" and _places[id] == "mug":
		_say("The sugar is in the coffee.")
	else:
		var was := _places[id]
		_places[id] = HELD
		_flags["moved_" + id] = true
		if id == "mug" and was == "switchboard" and _flags.get("coffee", false):
			_say("You take the mug back.")
		elif id == "batteries" and was == "clock":
			_say("You open the back of the clock and take the batteries.")
			_earn("batteries")
		elif id == "batteries" and was == "flashlight":
			_flags["light"] = false
			_say("You shake the batteries out of the flashlight.")
		elif id == "file":
			_say("You lift the file out.")
			_earn("file")
		elif id == "crank":
			_say("You take the crank handle out of the canister.") if was == "canister" else _say("You pull the handle out of its socket.")
		elif id == "umbrella":
			_say("Taken.")
		else:
			_say(_pick(["Taken.", "Got it."]))


func _drop(id: String) -> void:
	if not _has(id):
		_say("You aren't holding %s." % _the(id))
		return
	_places[id] = room
	_flags["moved_" + id] = true
	_say("Dropped." if id != "umbrella" else "You put down the umbrella.")


func _put(id: String, joiner: String, into: String) -> void:
	if id == "pot" and into == "mug":
		_coffee("fill", "mug", "pot")
		return
	if id == into:
		_say("You can't do that.")
		return
	if not _has(id):
		if _thing(id).get("take", false) and _reachable(id) and not (id == "paper" and _places[id] == "printer"):
			_places[id] = HELD
			_flags["moved_" + id] = true
			if id == "file":
				_earn("file")
		else:
			_say(_thing(id).get("fixed", "You would have to be holding it."))
			return
	if joiner == "under" or joiner == "behind":
		_say("There is no reason to put it there.")
		return
	match into:
		"flashlight":
			if id != "batteries":
				_say("It runs on batteries.")
				return
			_places[id] = "flashlight"
			_say("The batteries go in.")
		"clock":
			_say("You need them for the flashlight." if id == "batteries" else "It won't fit in the clock.")
		"canister":
			if id == "slip":
				_places[id] = "canister"
				_say("You roll up the slip and tuck it into the canister." + ("" if _flags.has("slip") else " It is still blank."))
			elif id == "crank":
				_say("There is no need to send it back.")
			else:
				_say("The canister is for paper.")
		"tube":
			_send(id)
		"mug":
			if id == "sugar":
				if not _flags.get("coffee", false):
					_say("Put coffee in the mug first.")
					return
				_places[id] = "mug"
				_flags["sugared"] = true
				_say("You put in two sugars and stir.")
			else:
				_say("You can't put that in the mug.")
		"switchboard", "operator":
			_leave_coffee(id)
		"printer":
			if id != "paper":
				_say("The printer only takes paper.")
				return
			_places[id] = "printer"
			_say("You feed in the first sheet and shut the lid. A light changes from PAPER OUT to READY.")
			_earn("paper")
		"drive":
			if not id.ends_with("tape"):
				_say("It only takes tapes.")
				return
			for old: String in ["indextape", "payrolltape", "blanktape"]:
				if _places[old] == "drive" and old != id:
					_places[old] = "rack"
					_say("You unload %s and hang it back on the rack." % _the(old))
			_places[id] = "drive"
			_say("You thread %s. The drive says READY." % _the(id))
		"rack":
			if id.ends_with("tape"):
				_places[id] = "rack"
				_say("You hang it up.")
			else:
				_say("That is for tapes.")
		"carriage":
			if id != "crank":
				_say("That does not fit the socket.")
				return
			_places[id] = "carriage"
			_say("The handle fits the socket.")
		"ninebox":
			if not _is_open(into):
				_say("Which box? You would have to open it first.")
			elif id == "file":
				_places[id] = "ninebox"
				_say("You put the file back.")
			else:
				_say("That does not belong in the box.")
		"enddesk", "person":
			_present(id)
		"fridge":
			if _is_open(into):
				_places[id] = into
				_say("You put it in the refrigerator.")
			else:
				_say("The refrigerator is closed.")
		"drawer":
			if _is_open(into):
				_places[id] = into
				_say("You put it in the drawer.")
			else:
				_say("The drawer is closed.")
		"safe":
			_say("You leave the safe empty.")
		"coats":
			_say("You keep it.")
		_:
			if _thing(id).get("take", false):
				_places[id] = room
				_flags["moved_" + id] = true
				_say("You put %s down by %s." % [_the(id), _the(into)])


func _send(id: String) -> void:
	if id != "canister":
		_say("It only takes canisters.")
		return
	if _places["crank"] == "canister":
		_say("There is something in the canister already. Take that out first.")
		return
	if _places["slip"] != "canister":
		_say("The canister is empty. You need to put a slip in it.")
		return
	if not _flags.has("slip"):
		_say("The slip is still blank. Walt needs the number of the file.")
		return
	_places["canister"] = NOWHERE
	_flags["tube"] = TUBE_TURNS
	_flags.erase("reply")
	_say("The tube takes the canister. You hear it rattle away overhead.")
	if String(_flags.slip) == POLICY:
		_earn("crank")


func _leave_coffee(id: String) -> void:
	if id != "mug":
		_places[id] = "switchboard"
		_say("\"No, thank you,\" she says. \"You keep it.\"" if id != "sandwich" else "\"That's Walt's,\" she says.")
		_places[id] = HELD
		return
	_places[id] = "switchboard"
	if not _flags.get("coffee", false):
		_say("\"Thank you,\" she says, \"but it's empty.\"")
	elif not _flags.get("sugared", false):
		_say("\"Thank you,\" she says. \"Could I have two sugars in it?\"")
	elif not _flags.get("served", false):
		_flags["served"] = true
		_flags["buzzed"] = true
		_flags["coffee"] = false
		_say("You put the mug down. The operator drinks half of it.\n\n\"Thank you,\" she says. \"I'll open the door for you.\" She presses a key, and the steel door buzzes down the corridor.")
		_earn("coffee")


func _coffee(verb: String, id: String, other: String) -> void:
	if verb == "stir":
		if _flags.get("coffee", false) and _places["sugar"] != "mug" and _has("sugar"):
			_put("sugar", "in", "mug")
		else:
			_say("You stir it.")
		return
	if id == "sugar":
		_put("sugar", "in", "mug")
		return
	if verb == "pour" and id == "mug":
		_say("You keep the coffee.")
		return
	if id == "pot" and (other.is_empty() or other == "mug"):
		id = "mug"
	if id != "mug" and other != "mug":
		_say("You can't fill that.")
	elif not _is_near("mug"):
		_say("You need a mug.")
	elif _flags.get("coffee", false):
		_say("It is full already.")
	elif room != "kitchen":
		_say("There is no coffee here.")
	else:
		_flags["coffee"] = true
		_places["mug"] = HELD
		_say("You fill the mug.")


func _open(id: String, with: String) -> void:
	match id:
		"door_brandt":
			if _flags.get("office", false):
				_say("It is open.")
			else:
				_unlock(id, with)
			return
		"door_archive":
			if _flags.get("archive", false):
				_say("It is open.")
			else:
				_unlock(id, with)
			return
		"door_stairs":
			_say("It is open. Beyond it, stairs go up." if _flags.get("buzzed", false) else "There is no handle on this side. AFTER HOURS, ASK THE OPERATOR.")
			return
		"painting":
			_move_painting()
			return
		"safe":
			if not _is_open(id):
				_say("It is locked. The dial takes three numbers. You could DIAL them.")
				return
		"ninebox":
			if not _is_open(id) and not _flags.get("known", false) and BOX not in _dobj_words:
				_say("There are hundreds of boxes. You need to know the number.")
				return
		"clock":
			_say("You can't reach it from here." if not _flags.get("on_chair", false) else "The back is open. Two batteries sit in it." if _places["batteries"] == "clock" else "It is open, and empty.")
			return
		"window":
			_say(_thing(id).fixed)
			return
	if not _thing(id).get("lid", false):
		_say("It does not open." if id not in ["canister", "flashlight"] else "You don't have to open it. Just put things in it.")
	elif _is_open(id):
		_say("It is already open.")
	else:
		_flags["open_" + id] = true
		var inside := _contents(id)
		if id == "ninebox":
			_say("You slide out 9-C-26 and lift the lid. There is one gray file inside: 26-0417.")
		elif inside.is_empty():
			_say("You open %s. It is empty." % _the(id))
		else:
			_say("You open %s. Inside: %s." % [_the(id), _list(inside)])


func _close(id: String) -> void:
	if id == "safe" or id == "ninebox":
		_say("You leave it open.")
	elif _thing(id).get("lid", false) and _is_open(id):
		_flags["open_" + id] = false
		_say("Closed.")
	else:
		_say("You can't close that.")


func _unlock(id: String, with: String) -> void:
	var needs: String = {"door_brandt": "smallkey", "door_archive": "archivekey"}.get(id, "")
	if id == "safe":
		_say("It needs numbers, not a key. DIAL three numbers.")
	elif needs.is_empty():
		_say("It isn't locked.")
	elif _flags.get("office" if id == "door_brandt" else "archive", false):
		_say("It is unlocked already.")
	elif not with.is_empty() and with != needs:
		_say("%s does not fit." % _the(with).capitalize())
	elif not _has(needs):
		_say("You do not have the key for it.")
	elif id == "door_brandt":
		_open_office()
	else:
		_open_archive()


func _turn_on(id: String) -> void:
	match id:
		"flashlight":
			if _places["batteries"] != "flashlight":
				_say("Nothing happens. There are no batteries in it.")
			elif _flags.get("light", false):
				_say("It is on.")
			else:
				var was_dark := not _lit()
				_flags["light"] = true
				_say("The flashlight comes on.")
				_earn("light")
				if was_dark:
					_describe_room(true)
		"printer", "button":
			_print()
		"dictation":
			_do("play", id, "", "")
		"terminal", "mainframe", "reader", "pot":
			_say("It is on already.")
		_:
			_say("It has no switch.")


func _turn_off(id: String) -> void:
	if id == "flashlight":
		_say("The flashlight goes off." if _flags.get("light", false) else "It is off.")
		_flags["light"] = false
	elif id == "terminal":
		_say("Somebody may be using it. You leave it on.")
	else:
		_say("You leave it as it is.")


func _shift(verb: String, id: String, joiner: String, other: String) -> void:
	match id:
		"painting":
			_move_painting()
		"typewriter":
			_look_beyond(id, "look under")
		"button":
			_print()
		"safe":
			_say("It takes three numbers: DIAL them.")
		"chair":
			_say("You roll the chair around and put it back under the clock.")
		"crank", "carriage":
			if room != "stacks":
				_say("You turn it in the air.")
			elif _places["crank"] != "carriage":
				_say("The carriage needs a handle in its socket." if _places["crank"] != HELD else "It has to go in the socket first. PUT CRANK ON CARRIAGE.")
			else:
				_crank(int(_flags.aisle) + 1)
		"door_brandt", "door_archive", "door_stairs", "drawer", "fridge":
			_open(id, "")
		"person":
			_say("No.")
		"flashlight":
			_turn_on(id)
		_:
			if verb == "push" and id in ["mainframe", "switchboard"]:
				_say("You press it. Nothing changes.")
			else:
				_say("You give it a %s. Nothing happens." % ("turn" if verb == "turn" else verb))


func _crank(to: int) -> void:
	if to > LAST_AISLE:
		_say("The handle stops. That is as far as it goes.")
		return
	if to < 1:
		_say("It starts at 1.")
		return
	if to == int(_flags.aisle):
		_say("That one is open now.")
		return
	_flags["aisle"] = to
	if to == LAST_AISLE:
		_say("You keep turning past the 8. The shelves roll along and one more aisle opens. It has no number over it.")
		_earn("aisle")
	else:
		_say("The shelves roll along. Aisle %d opens." % to)


## "turn dial to ..." is a combination, and "turn crank to 9" is an aisle.
func _wants_combination(first: PackedStringArray, second: PackedStringArray) -> bool:
	var numbers := _digits(" ".join(second))
	if numbers.is_empty():
		numbers = _digits(" ".join(first))
	return not numbers.is_empty()


func _digits(text: String) -> PackedStringArray:
	var found := PackedStringArray()
	for part: String in text.replace("-", " ").replace("/", " ").split(" ", false):
		if part.is_valid_int():
			found.append(part)
	return found


func _dial(words: PackedStringArray) -> void:
	var spelled := " ".join(words)
	for number: Array in [["october", "10"], ["oct", "10"], ["1986", "86"], ["one", "1"], ["two", "2"], ["three", "3"], ["four", "4"], ["five", "5"], ["six", "6"], ["seven", "7"], ["eight", "8"], ["nine", "9"]]:
		spelled = (" " + spelled + " ").replace(" %s " % number[0], " %s " % number[1])
	var numbers := _digits(spelled)
	if room == "stacks" and not numbers.is_empty():
		if _places["crank"] != "carriage":
			_say("The carriage needs a handle in its socket.")
		else:
			_crank(int(numbers[0]))
		_tick()
		return
	if room == "reception":
		_say("\"Who do you want to call?\" says the operator. You could ASK her something.")
		_tick()
		return
	if room != "brandt" or not "safe" in _scope():
		_say("There is nothing here to dial.")
		return
	if _is_open("safe"):
		_say("It is open already.")
		return
	if numbers.size() == 1 and numbers[0].length() == 6:
		numbers = PackedStringArray([numbers[0].substr(0, 2), numbers[0].substr(2, 2), numbers[0].substr(4, 2)])
	if numbers.size() != 3:
		_say("It takes three numbers, as in DIAL 1-2-3.")
		return
	if numbers == PackedStringArray(COMBINATION):
		_flags["open_safe"] = true
		_say("The safe opens. Inside: %s." % _list(_contents("safe")))
		_earn("safe")
	else:
		_say(_pick(["The safe stays locked.", "Nothing happens.", "That is not the combination."]))
	_tick()


func _write(first: PackedStringArray, second: PackedStringArray, joiner: String) -> void:
	# "write 26-0417 on slip", "fill in slip", "write on slip"
	var what := " ".join(first)
	if joiner == "" and _matches(first, _scope()).has("slip"):
		what = ""
		second = PackedStringArray(["slip"])
	var on := "slip" if second.is_empty() else ""
	for id: String in _matches(second, _scope()):
		on = id if id in ["slip", "file"] or on.is_empty() else on
	if on == "file":
		_sign("file", "")
		_tick()
		return
	if on != "slip":
		_say("You shouldn't write on that.")
		return
	if "slip" not in _scope():
		_say("You have nothing to write on.")
		return
	if not _has("pencil") and not _has("pen"):
		_say("You have nothing to write with.")
		return
	if what.is_empty():
		_say("What do you want to write on the slip?")
		_question = "write %s on slip"
		_choices = []
		return
	_flags["slip"] = what.left(40)
	_say("You write %s on the slip." % what.left(40).to_upper() + (" It looks right." if what == POLICY else " It is not the number Walt asked for."))
	_it = "slip"
	_tick()


func _sign(id: String, with: String) -> void:
	if id == "slip":
		_say("It only needs a number. WRITE it on the slip.")
	elif id != "file":
		_say("It does not need your signature.")
	elif _flags.get("signed", false):
		_say("You have signed it already.")
	elif with == "pencil" or (not _has("pen") and _has("pencil")):
		_say("It has to be signed in ink.")
	elif not _has("pen"):
		_say("You have nothing to sign it with. You need a pen.")
	else:
		_places["file"] = HELD
		_flags["signed"] = true
		_say("You sign on the last line.")
		_earn("signed")


func _present(id: String) -> void:
	if id != "file":
		_say("\"I only need the file,\" Walt says.")
		return
	if not _flags.get("signed", false):
		_say("Walt opens the file and hands it back. \"It still has to be signed,\" he says. \"In ink.\"")
		return
	_places[id] = "enddesk"
	_finish()


func _finish() -> void:
	won = true
	turns += 1
	_say("You put the file on the desk. Walt opens it, finds your signature on the last line, and stamps the page RENEWED.")
	_say("\"That's the last one for tonight,\" he says. \"Thank you, {name}. I'll put it back myself.\" He walks you to the freight elevator and presses the button for the lobby.")
	_earn("present")
	_say("*** THE POLICY IS RENEWED ***\n%d of 100 points, in %d turns. Rank: %s." % [score(), turns, rank()])


func _print() -> void:
	if room != "computer":
		_say("There is nothing here to print with.")
		return
	if _places["paper"] != "printer":
		_say("A small light on the printer says PAPER OUT.")
		return
	var text := ""
	if _places["indextape"] == "drive":
		_flags["known"] = true
		text = "ARCHIVE INDEX. 26-0417. THE VESPER BUILDING. AISLE 9, BAY C, BOX 26. That is box 9-C-26."
	elif _places["payrolltape"] == "drive":
		text = "PAYROLL, WEEK ENDING OCTOBER 17. A list of eighteen names, and one temp."
	elif _places["blanktape"] == "drive":
		text = "NO DATA."
	else:
		text = "MOUNT TAPE."
	_flags["printed"] = text
	_places["printout"] = room
	_flags["moved_printout"] = true
	_it = "printout"
	_say("The printer runs and drops a page into the tray. It says:\n\n" + text)
	if _places["indextape"] == "drive":
		_earn("printout")


# Talking

func _talk_here() -> void:
	if room == "reception":
		if _flags.get("served", false):
			_say("\"The door's open,\" says the operator. \"Walt is waiting for you.\"")
		else:
			_say("\"Good evening,\" says the operator. \"I'm Ivy. Walt said that you were coming. What do you need to know?\"")
	elif room == "end":
		_say("\"Put the file on the desk, please,\" says Walt.")
	else:
		_say("There is nobody here to talk to.")


func _ask(first: PackedStringArray, second: PackedStringArray, joiner: String, typed: String) -> void:
	var about := second if joiner in ["about", "for", "to"] else first
	if typed == "ask for":
		about = first
	if joiner.is_empty() and first.size() > 1: # "ask operator weather"
		about = first.slice(1)
	if room == "end":
		_say("\"Let's get the file done first,\" says Walt.")
		_tick()
		return
	if room != "reception":
		_say("There is nobody here to ask. The operator is at reception.")
		_tick()
		return
	_tick()
	for word: String in about:
		if word in ["stairs", "door", "steel", "buzz", "buzzer", "upstairs", "up"]:
			if _flags.get("buzzed", false):
				_say("\"The door is open,\" she says.")
			else:
				_say("\"I can open that door from here,\" she says. \"Would you bring me a coffee first? Two sugars, please. You can leave it on the switchboard.\"")
			return
	for word: String in about:
		if word == String(context.get("name", "")).to_lower():
			_say(_world.ask["me"])
			return
	for topic: String in _world.ask_words:
		for word: String in about:
			if word in String(_world.ask_words[topic]).split(" ") and word not in ["you", "line"]:
				_say(_world.ask[topic])
				return
	if about.is_empty():
		_say("\"What would you like to know?\" she says.")
		return
	_say(_pick([
		"\"I don't know,\" she says.",
		"\"You would have to ask Marjorie on Monday,\" she says.",
		"\"Hold on, please.\" She takes a call. \"Sorry, what was that?\"",
		"\"Walt might know,\" she says.",
	]))


func _tell(first: PackedStringArray, _second: PackedStringArray, tail: String) -> void:
	if tail.is_empty():
		_say("Say what?")
		_question = "say %s"
		return
	if room == "reception":
		_say("\"I see,\" says the operator.")
	elif first.size() > 0 and first[0] in ["hello", "hi"]:
		_bare_verb("hello")
		return
	else:
		_say("You say it aloud.")
	_tick()


func _look_up(first: PackedStringArray, _second: PackedStringArray, tail: String) -> void:
	if room != "counter":
		if room == "stacks" or room == "nine" or room == "aisle":
			_say("The card catalog is at the counter.")
		elif _matches(first, _scope()).size() > 0:
			_say("It is right here.")
		else:
			_say("You don't know where that is.")
		return
	var who := " ".join(first)
	if tail.is_empty() or who.is_empty() or who == "catalog":
		_say("Look up whom?")
		_question = "look up %s"
		return
	var named := String(context.get("name", "")).to_lower()
	if who == POLICY or who == "building":
		_say("26-0417. THE VESPER BUILDING. AISLE 9.")
	elif who in ["me", "myself", "yourself", "you", "player"] or who == named:
		_say("There is a card with your name and address. You have a household policy.")
	elif who.contains("ivy"):
		_say("IVY. There is no surname on the card.")
	elif who.contains("walt") or who.contains("pruitt"):
		_say("PRUITT, WALTER. Life, since 1952.")
	elif who.contains("brandt") or who.contains("quill") or who.contains("talley") or who.contains("sloan") or who.contains("okafor"):
		_say("There is a card. The policy is paid up.")
	else:
		_say("%s. There is no card under that name." % who.left(30).to_upper())
	_tick()


func _type(first: PackedStringArray) -> void:
	if room == "pool":
		_say("You type a line on Dolores's machine.")
	elif room == "computer":
		_say("You type %s. The screen says: ENTER A TAPE NUMBER." % " ".join(first).to_upper().left(30))
	elif room == "end":
		_say("Walt is using the keyboard.")
	else:
		_say("There is nothing here to type on.")
	_tick()


func _eat(id: String) -> void:
	match id:
		"sandwich":
			_say("That is Walt's. You put it back in its paper.")
		"sugar":
			_say("You need the sugar for the coffee.")
		"file":
			_say("You shouldn't eat that.")
		"plant":
			_say("You shouldn't eat that.")
		"mug", "pot":
			_do("drink", id, "", "")
		_:
			_say("You can't eat that.")


func _use(id: String, joiner: String, other: String) -> void:
	if not other.is_empty() and joiner in ["on", "in", "with", "to"]:
		if id.contains("key") and other.begins_with("door"):
			_unlock(other, id)
		elif id == "pen" or id == "pencil":
			if other == "file":
				_sign(other, id)
			else:
				_say("WRITE something on it.")
		else:
			_put(id, "in", other)
		return
	match id:
		"flashlight":
			_turn_on(id)
		"printer", "button":
			_print()
		"switchboard", "operator":
			_talk_here()
		"crank", "carriage":
			_shift("turn", id, "", "")
		"bell":
			_do("ring", id, "", "")
		"dictation":
			_do("play", id, "", "")
		"chair":
			_do("stand", id, "", "")
		"catalog":
			_say("LOOK UP somebody.")
		"smallkey", "archivekey":
			for door: String in ["door_brandt", "door_archive", "door_stairs"]:
				if door in _scope():
					_unlock(door, id)
					return
			_say("There is no lock here for it.")
		"terminal":
			_examine(id, true)
		"putter":
			_bare_verb("golf")
		_:
			_say("How? Try a more exact command.")
