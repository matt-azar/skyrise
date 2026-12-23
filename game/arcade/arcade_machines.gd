class_name ArcadeMachines
## Read-only facts about the arcade's machines, from data/arcade.json.

const PATH := "res://data/arcade.json"
const GAMES := "res://game/arcade/games/"

static var _data: Dictionary = {}


static func all() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(PATH).get("machines", {})
	return _data


static func machine(id: String) -> Dictionary:
	return all().get(id, {})


## A new copy of a machine's game, showing its title page.
static func make_game(id: String) -> ArcadeGame:
	var facts := machine(id)
	var game := (load(GAMES + String(facts.game) + ".gd") as GDScript).new() as ArcadeGame
	if facts.has("program"):
		game.set(&"program", facts.program)
		game.set(&"speed", int(facts.speed))
		game.set(&"on_color", Color(String(facts.on)))
		game.set(&"off_color", Color(String(facts.off)))
		game.title = facts.title
		game.credit = facts.credit
		game.controls = PackedStringArray(facts.controls)
		game.ink = Color(String(facts.trim))
	return game
