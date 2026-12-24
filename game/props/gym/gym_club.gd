class_name GymClub
## What the parts of the Lapwing Athletic Club share: colors, records and news.

const WHITE := "#f1ece0 r0.7"
const INK := "#1c2b4a r0.6"
const COBALT := "#1f57b8 r0.5" ## The pool.
const SKY := "#7fb9e0 r0.5" ## Gymnastics and climbing.
const ORANGE := "#e4572e r0.5" ## The court.
const YELLOW := "#f2b632 r0.5" ## Training and the track.
const GREEN := "#3f8f5f r0.5" ## The baths.

const LISTENERS := &"gym_listeners"
const RECORDS := "res://data/gym/records.json"

static var _records: Dictionary = {}


## Tells the whole club something happened. Nodes in the group "gym_listeners" get
## `heard(what: StringName, details: Dictionary)`.
static func tell(from: Node, what: StringName, details: Dictionary = {}) -> void:
	if from.is_inside_tree():
		from.get_tree().call_group(LISTENERS, &"heard", what, details)


## Every record the club keeps, by id, in the order of the board.
static func records() -> Dictionary:
	if _records.is_empty():
		_records = Building.read_json(RECORDS).records
	return _records


## The player's best so far, or NAN.
static func best(id: String) -> float:
	return float(Facts.value("gym.best." + id, NAN))


## Hands in a result. Returns true if it is the player's best yet. Everyone hears
## `record` with the id, the value, and whether it beats the name on the board.
static func post(from: Node, id: String, value: float) -> bool:
	assert(records().has(id), "data/gym/records.json has no " + id)
	var old := best(id)
	if not is_nan(old) and not beats(id, value, old):
		return false
	Facts.put("gym.best." + id, value)
	tell(from, &"record", {"id": id, "value": value, "beats_board": beats(id, value, records()[id].mark)})
	return true


static func beats(id: String, value: float, other: float) -> bool:
	return value < other if records()[id].get("least", false) else value > other


## A result as the board writes it, such as "0:21.4" or "12".
static func written(id: String, value: float) -> String:
	if is_nan(value):
		return "-"
	if records()[id].unit == "time":
		return "%d:%04.1f" % [floori(value / 60.0), fmod(value, 60.0)]
	return str(roundi(value)) if records()[id].unit == "count" else "%d %s" % [roundi(value), records()[id].unit]
