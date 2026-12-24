class_name Office80Tubes
## The people and rules at the ends of the Aerotube network: who answers a slip,
## what they send, and how a capsule's contents are remembered. The words are in
## data/office80/tube_replies.json.

## The station whose label has worn off. In floor data its letter is "".
const WORN := "?"
const LETTERS: Array[String] = ["A", "B", "C", "D", "E", "F", WORN]
const WORDS := "res://data/office80/tube_replies.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(WORDS)
	return _data


static func title(letter: String) -> String:
	var called: String = data().stations[letter].name
	return called if letter == WORN else "%s, %s" % [letter, called]


## A slip with a request on it, as the player's paper.
static func slip(request: String, to: String, from: String) -> Held:
	var held := Office80Sheets.hold(slip_sheet(request, to, from))
	held.data["request"] = request
	return held


static func slip_sheet(request: String, to: String, from: String) -> Dictionary:
	return {"name": "request slip", "style": "typed", "size": [0.15, 0.11], "paper": "f1ead2", "accent": "2f6a66", "pages": [[
		{"title": "AEROTUBE REQUEST", "points": 44, "center": true}, {"line": 1},
		{"small": "TO: %s      FROM: %s" % ["____" if to == WORN else title(to), "____" if from == WORN else title(from)]},
		{"hand": request, "points": 78},
	]]}


## Picks an answer. `given` counts what this network has already said, and is
## updated, so asking twice goes on to the next answer.
static func answer(request: String, at: String, given: Dictionary) -> Dictionary:
	var said := " %s " % _plain(request)
	var best: Array[Dictionary] = []
	var best_score := 0
	for reply: Dictionary in data().replies:
		if reply.from != at and not (reply.from == "*" and at != WORN):
			continue
		var score := 0
		if (reply.words as Array).is_empty():
			score = 0
		else:
			for word: String in reply.words:
				if (" %s " % _plain(word)) in said if word != "(empty)" else request.is_empty():
					score = maxi(score, 1 + word.length())
			if score == 0:
				continue
		if score > best_score:
			best.clear()
			best_score = score
		if score == best_score:
			best.append(reply)
	var chosen := best[0]
	for reply: Dictionary in best:
		if int(given.get(reply.id, 0)) < int(given.get(chosen.id, 0)):
			chosen = reply
	return use_reply(chosen, request, given)


## Turns an entry of the data into something to send.
static func use_reply(reply: Dictionary, request: String, given: Dictionary) -> Dictionary:
	given[reply.id] = int(given.get(reply.id, 0)) + 1
	if reply.has("fact"):
		Facts.put(reply.fact, true, ["office80"])
	var from: String = reply.get("answers", reply.from)
	return {"id": reply.id, "from": from, "sheet": sheet(reply, from, request), "thing": reply.get("thing", "")}


## A reply on the paper its sender uses.
static func sheet(reply: Dictionary, from: String, request: String) -> Dictionary:
	var sender: Dictionary = data().stations[from]
	var made := (sender.sheet as Dictionary).duplicate()
	made.merge(reply.get("sheet", {}), true)
	made.name = reply.get("name", made.name)
	if reply.has("pages"):
		made["pages"] = reply.pages
	else:
		made["pages"] = [(sender.head as Array) + (reply.blocks as Array) + (sender.foot as Array)]
	var clock := Time.get_time_dict_from_system()
	var hour: int = clock.hour
	var known := {"request": request.left(48), "time": "%d:%02d %s" % [(hour + 11) % 12 + 1, clock.minute, "PM" if hour > 11 else "AM"],
		"n": str(417 + absi(request.hash()) % 9000)}
	return _fill(made, known)


static func _fill(value: Variant, known: Dictionary) -> Variant:
	if value is String:
		return (value as String).format(known)
	if value is Array:
		return (value as Array).map(func(item: Variant) -> Variant: return _fill(item, known))
	if value is Dictionary:
		var filled := {}
		for key: String in value:
			filled[key] = _fill(value[key], known)
		return filled
	return value


static func _plain(text: String) -> String:
	var plain := ""
	for letter: String in text.to_lower().replace("'", "").replace("’", ""):
		plain += letter if letter >= "a" and letter <= "z" or letter >= "0" and letter <= "9" else " "
	return " ".join(plain.split(" ", false))


## What a reply arrives as: its paper, or a small thing.
static func contents(reply: Dictionary) -> Held:
	return Office80TubeThings.make(reply.thing, reply.sheet) if not String(reply.thing).is_empty() else Office80Sheets.hold(reply.sheet)


## For saves: a capsule as plain data. Paper and the network's own small things
## survive. Anything else becomes a receipt for it.
static func pack(capsule: Office80Capsule) -> Dictionary:
	var packed := {"from": capsule.from, "reply": capsule.is_reply}
	var thing := capsule.contents
	if thing == null:
		return packed
	if thing.data.has("tube_thing"):
		packed["thing"] = thing.data.tube_thing
		packed["sheet"] = thing.data.get("tube_note", {})
	elif not OfficePaper.sheet_of(thing).is_empty():
		packed["sheet"] = OfficePaper.sheet_of(thing).duplicate(true)
		if thing.data.has("request"):
			packed["request"] = thing.data.request
	else:
		packed["sheet"] = {"name": "receipt", "style": "typed", "size": [0.15, 0.11], "pages": [[
				{"title": "AEROTUBE RECEIPT", "points": 44}, {"line": 1}, {"text": "1 " + thing.title.to_lower()},
				{"text": "Removed from the basket after hours. Ask at the mail room."}]]}
	return packed


static func unpack(packed: Dictionary) -> Office80Capsule:
	var thing: Held = null
	if packed.has("thing"):
		thing = Office80TubeThings.make(packed.thing, packed.get("sheet", {}))
	elif packed.has("sheet"):
		thing = Office80Sheets.hold(packed.sheet)
		if packed.has("request"):
			thing.data["request"] = packed.request
	var capsule := Office80Capsule.make(thing, packed.get("from", ""))
	capsule.is_reply = packed.get("reply", false)
	return capsule
