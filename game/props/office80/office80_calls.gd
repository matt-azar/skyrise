class_name Office80Calls
## Who answers which number, and how far each of them has got. Shared by every
## phone. See data/office80/phones.json.

const DATA := "res://data/office80/phones.json"

static var _book: Dictionary = {}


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
