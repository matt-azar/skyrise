class_name CathedralOrganStops
## What the great organ has, from data/cathedral/organ_stops.json: its divisions, stops, couplers, pistons,
## and which stops are also recorded together. Divisions count 0 pedal, 1 choir, 2 great, 3 swell.

const FILE := "res://data/cathedral/organ_stops.json"
const ORDER: Array[String] = ["pedal", "choir", "great", "swell"]
const NAMELESS := "nameless" ## The Echo, which sounds in the crypt. Saves know it by this name.

static var _data: Dictionary = {}
static var _by_id: Dictionary[String, Dictionary] = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(FILE)
		for d: int in ORDER.size():
			for stop: Dictionary in _data.divisions[ORDER[d]].stops:
				stop["division"] = d
				_by_id[String(stop.id)] = stop
		for coupler: Dictionary in _data.couplers:
			coupler["from"] = ORDER.find(String(coupler.from))
			coupler["to"] = ORDER.find(String(coupler.to))
			_by_id[String(coupler.id)] = coupler
	return _data


static func division(d: int) -> Dictionary:
	return data().divisions[ORDER[d]]


static func couplers() -> Array:
	return data().couplers


## A stop or a coupler, or an empty dictionary.
static func one(id: String) -> Dictionary:
	data()
	return _by_id.get(id, {})


static func title(id: String) -> String:
	if id == NAMELESS:
		return "Echo"
	var what := one(id)
	return String(what.name) + (" " + String(what.feet) if not String(what.get("feet", "")).is_empty() else "") if not what.is_empty() else id
