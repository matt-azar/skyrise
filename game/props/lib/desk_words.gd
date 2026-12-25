class_name LibDeskWords
## The desk's own words, from data/grand_library/desk.json.

const FILE := "res://data/grand_library/desk.json"

static var _data: Dictionary = {}


static func all() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(FILE)
	return _data


## The rows on a book's own card, [due, reader], always the same for one book. A few
## have the same last reader.
static func card_rows(entry: Dictionary) -> Array[Array]:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(String(entry.get("id", "")))
	var names: Array = all().readers
	var rows: Array[Array] = []
	var year := maxi(1911, int(entry.get("year", 1911)) + 1) + dice.randi_range(0, 3)
	for i: int in dice.randi_range(3, 7):
		rows.append(["%s %d %d" % [LibDeskLoans.MONTHS[dice.randi() % 12], dice.randi_range(1, 28), year], names[dice.randi() % names.size()]])
		year += dice.randi_range(1, 7)
	if LibFront.has_ivy(String(entry.get("id", ""))): # As on the slip pasted inside.
		rows.append([LibDeskLoans.due(), "Ivy"])
	return rows


## Where a case is, in words: "Reading Room, west wall, first case".
static func place_of(entry: Dictionary) -> String:
	return String((all().cases as Dictionary).get(String(entry.get("case", "")), "somewhere in the building"))


## A line from a list, one after another.
static func next_of(list: String, count: int) -> String:
	var lines: Array = all()[list]
	return String(lines[count % lines.size()])
