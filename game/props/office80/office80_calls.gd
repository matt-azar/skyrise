class_name Office80Calls
## Who answers which number, how far each of them has got, and what the player
## was doing before they called. Shared by every phone. See data/office80/phones.json.

const DATA := "res://data/office80/phones.json"
const FORGOTTEN := 900.0

static var _book: Dictionary = {}
static var _deed := ""
static var _deed_at := -INF
static var _calls_since := 0


static func book() -> Dictionary:
	if _book.is_empty():
		_book = Building.read_json(DATA)
	return _book


static func name_of(extension: String) -> String:
	return String((book().extensions as Dictionary).get(extension, {}).get("name", ""))


## Where dialed digits lead: an extension, "own", "outside", "wrong", or "" if
## more digits could still follow. `done` means the caller has stopped dialing.
static func route(digits: String, own: String, done := false) -> String:
	if digits.is_empty():
		return ""
	if digits == own:
		return "own"
	if (book().extensions as Dictionary).has(digits) and (digits.length() > 1 or done):
		return digits
	if digits.contains("*") or digits.contains("#"):
		return "wrong"
	if digits.length() >= 7:
		return "outside"
	if done or (digits.length() == 3 and digits.begins_with("1")):
		return "wrong"
	return ""


## The next thing said on a line: a list of voice ids, or empty when it is busy.
## Each call moves on, and after the last one the line is busy once.
static func next_call(line: String, calls: Array) -> Array:
	var count := _count(line)
	var turn := count % (calls.size() + 1)
	return calls[turn] if turn < calls.size() else []


## How often a line has been rung, before this time.
static func _count(line: String) -> int:
	var fact := "office80.calls." + line
	var before := int(Facts.value(fact, 0))
	Facts.put(fact, before + 1, ["office80"])
	return before


static func ivy(sitting: bool) -> Array:
	var calls: Array = book().extensions["226"].calls
	var count := _count("226")
	var both: Array = calls[count] if count < calls.size() else [calls.pick_random()[0], calls.pick_random()[1]]
	return [both[0], "ivy_did_" + ("sit" if sitting else deed()), both[1]]


## What the player did last, in Ivy's words.
static func deed() -> String:
	if _calls_since >= 3:
		return "calls"
	return _deed if not _deed.is_empty() and _now() - _deed_at < FORGOTTEN else "walk"


static func called() -> void:
	_calls_since += 1


static func forget() -> void:
	_deed = ""
	_calls_since = 0


## Hears everything announced to Facts.
static func on_event(event: StringName, data: Dictionary) -> void:
	var found := ""
	if event == &"item_read":
		found = "read"
	elif event == &"device_used":
		var subject := String(data.get("subject", "")).to_lower().replace("office80", "")
		if subject.contains("phone") and not subject.contains("dictaphone"):
			return
		var kinds: Dictionary = book().deeds
		for kind: String in kinds:
			for word: String in kinds[kind]:
				if found.is_empty() and subject.contains(word):
					found = kind
	if not found.is_empty():
		_deed = found
		_deed_at = _now()
		_calls_since = 0


static func listen() -> void:
	if not Facts.event.is_connected(on_event):
		Facts.event.connect(on_event)


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
