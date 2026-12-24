class_name FreightFinds
## Writes the paper tags of the lost and found from data/basement_freight/finds.json.
## The same shelf and place always gives the same tag.

const FILE := "res://data/basement_freight/finds.json"
const MONTHS: Array[String] = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
const COLORS: Dictionary[String, String] = {
	"#2b2a2a": "black", "#5a4636": "brown", "#3c4a58": "blue", "#6b2f2a": "red", "#46543c": "green", "#8a7a5c": "tan",
	"#5b3420": "brown", "#2a2320": "black", "#7a5230": "tan", "#3a2a2c": "oxblood", "#8c6a44": "pale",
	"#a63a2c": "red", "#2f5d7c": "blue", "#3f6b4a": "green", "#c39a3a": "yellow", "#d8d0bc": "white", "#6b4a6e": "purple",
}
const PLAIN: Array[String] = ["nothing", "book", "picture", "suitcase", "trunk", "globe", "sewing_box"]

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(FILE)
	return _data


## `key` is anything that names the place on the shelf, such as "4b07:12".
static func tag(key: String, kind: String, tint: String) -> Dictionary:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(key)
	var words := data()
	var title := String(words.names.get(kind, kind))
	if COLORS.has(tint) and FreightThings.tints(kind).size() > 3 and not kind in PLAIN:
		title += ", " + COLORS[tint]
	var homes: Dictionary = words.homes
	var places: Array = words.places[homes.get(kind, "any")] if homes.has(kind) and dice.randf() < 0.8 else words.places.any
	var notes: Array = words.notes[kind] if (words.notes as Dictionary).has(kind) and dice.randf() < 0.55 else words.notes.any
	return {
		"title": title,
		"number": str(1000 + absi(hash(key + "n")) % 8999),
		"place": String(places[dice.randi() % places.size()]),
		"date": "%s %d, %d" % [MONTHS[dice.randi() % 12], dice.randi_range(1, 28), 1931 + int(pow(dice.randf(), 0.6) * 38.0)],
		"note": String(notes[dice.randi() % notes.size()]),
	}


static func today() -> String:
	var now := Time.get_datetime_dict_from_system()
	return "%s %d, %d" % [MONTHS[int(now.month) - 1], now.day, now.year]


## The time a few minutes ago, such as "4:12 PM".
static func minutes_ago(minutes: int) -> String:
	var now := Time.get_datetime_dict_from_system()
	var at := (int(now.hour) * 60 + int(now.minute) - minutes + 1440) % 1440
	return "%d:%02d %s" % [(at / 60 + 11) % 12 + 1, at % 60, "PM" if at >= 720 else "AM"]


static func one_line(tag_of: Dictionary) -> String:
	var note := String(tag_of.get("note", ""))
	return "%s. Found: %s. %s.%s" % [tag_of.title, tag_of.place, tag_of.date, " " + note if not note.is_empty() else ""]
