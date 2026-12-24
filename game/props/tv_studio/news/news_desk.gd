class_name NewsDesk
## What the newsroom knows tonight: how far the story of the street lamps has
## come. The teletypes, the board, the map and the first draft all read it. The
## words are in data/tv/news.json.

const PATH := "res://data/tv/news.json"
const STORE := "tv_studio/news"
const LISTENERS := &"tv_news_listeners" # Told `story_moved()` when the lead grows.
const LAST_STAGE := 4

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = Building.read_json(PATH)
	return _data


static func state() -> Dictionary:
	return Save.section("stations").get_or_add(STORE, {})


## How many leads on the lamps have come in, from 0 to 4.
static func stage() -> int:
	return int(state().get("stage", 0))


static func reach_stage(from: Node, now: int) -> void:
	if now <= stage():
		return
	state()["stage"] = mini(now, LAST_STAGE)
	from.get_tree().call_group(LISTENERS, &"story_moved")
