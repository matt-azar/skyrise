class_name NewsDesk
## What the newsroom knows tonight: how far the story of the lit window has come,
## and the last line anybody typed. The teletypes, the board, the map and the
## first draft all read it. The words are in data/tv/news.json.

const PATH := "res://data/tv/news.json"
const STORE := "tv_studio/news"
const LAMPS := &"tv_news_lamps"
const LISTENERS := &"tv_news_listeners" # Told `story_moved()` when the lead grows.
const LAST_STAGE := 4
const LONGEST := 34

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(PATH)
	return _data


static func state() -> Dictionary:
	return Save.section("stations").get_or_add(STORE, {})


## How many leads on the window have come in, from 0 to 4.
static func stage() -> int:
	return int(state().get("stage", 0))


static func reach_stage(from: Node, now: int) -> void:
	if now <= stage():
		return
	state()["stage"] = mini(now, LAST_STAGE)
	from.get_tree().call_group(LISTENERS, &"story_moved")


## Remembers the last real line typed, for the wire to quote.
static func overheard(line: String) -> void:
	var words := line.strip_edges()
	if words.length() >= 6:
		state()["typed"] = words.left(LONGEST)


## Fills in what the wire says about this room.
static func fill(from: Node, line: String) -> String:
	if "{lamps}" in line:
		var lit := 0
		for lamp: Node in from.get_tree().get_nodes_in_group(LAMPS):
			lit += 1 if bool(lamp.get(&"on")) else 0
		line = line.replace("{lamps}", "NO LAMPS" if lit == 0 else "ONE LAMP" if lit == 1 else "%d LAMPS" % lit)
	return line.replace("{typed}", String(state().get("typed", "NOW IS THE TIME")).to_upper())
