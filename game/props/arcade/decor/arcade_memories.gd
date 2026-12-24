class_name ArcadeMemories
## What the collector knows about each home game, from data/arcade_decor.json.

const PATH := "res://data/arcade_decor.json"
## The ones that still run on the Halfmoon by the television.
const PLAYABLE: Array[String] = ["night_watch", "moth_hour", "dead_orbit", "empty_avenue", "blackout"]

static var _games: Dictionary = {}


static func games() -> Dictionary:
	if _games.is_empty():
		_games = Building.read_json(PATH).get("games", {})
	return _games


static func game(id: String) -> Dictionary:
	return games().get(id, {})


static func title(id: String) -> String:
	return String(game(id).get("title", id.capitalize()))


## The games whose cartridges are only for looking at.
static func silent() -> Array[String]:
	var found: Array[String] = []
	for id: String in games():
		if not id in PLAYABLE:
			found.append(id)
	return found
