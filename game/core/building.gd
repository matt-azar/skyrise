class_name Building
## Read-only facts about the tower, from data/building.json.

const PATH := "res://data/building.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		_data = read_json(PATH)
	return _data


static func read_json(path: String) -> Dictionary:
	var json := JSON.new()
	var error := json.parse(FileAccess.get_file_as_string(path))
	if error != OK or not json.data is Dictionary:
		push_error("%s:%d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return {}
	return json.data


## Elevator stops, lowest first. Each has level, label, floor and name.
static func stops() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	result.assign(data().stops)
	return result


## The stop at a level, or an empty dictionary.
static func stop_at(level: int) -> Dictionary:
	for stop: Dictionary in stops():
		if int(stop.level) == level:
			return stop
	return {}


## Height of a level's floor above the street, in metres.
static func elevation(level: int) -> float:
	if level <= 1:
		return 0.0
	return float(data().lobby_height) + (level - 2) * float(data().storey_height)


static func scene_path(floor_id: String) -> String:
	return "res://floors/%s/floor.tscn" % floor_id


## The floor with its baked lighting, made by scripts/bake.
static func lit_path(floor_id: String) -> String:
	return "res://floors/%s/lit.tscn" % floor_id


## Changes whenever something a bake depends on does. Only the editor build has
## these files as text.
static func bake_key(floor_id: String) -> String:
	var text := ""
	for file: String in ["generated.tscn", "floor.tscn"]:
		text += FileAccess.get_file_as_string("res://floors/%s/%s" % [floor_id, file])
	var scenes := RegEx.create_from_string("type=\"PackedScene\".* path=\"(res://game/[^\"]+)\"")
	for found: RegExMatch in scenes.search_all(text):
		text += FileAccess.get_file_as_string(found.get_string(1))
	return text.md5_text()
