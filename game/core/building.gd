class_name Building
## Read-only facts about the tower, from data/building.json.

const PATH := "res://data/building.json"
## How the second line of a generated scene starts. See SceneStamp.
const STAMP := "; built from "

## Gave its levels to the finale. The best of its rooms stand in Limbo's castle, and its tests
## still try them where they were.
const REPLACED := "penthouse"

## Whether the finale is part of the building. Only the penthouse's tests turn it off.
static var with_finale := true:
	set(on):
		with_finale = on
		_counted = 0 # So that the stops are looked through again.

## The new ending while it is built: `--finale --next` shows it instead of the levels it replaces.
static var with_next := Args.has("next"):
	set(on):
		with_next = on
		_counted = 0

static var _data: Dictionary = {}
## The stop at each level, and the storeys of each floor asked about so far.
static var _at: Dictionary[int, Dictionary] = {}
static var _storeys: Dictionary[String, Array] = {}
static var _counted := 0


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


## Floors that changed place: each has the floor's old name, from, to and now.
static func moved() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	result.assign(data().get("moved", []))
	return result


## Floors that closed for good, each with the levels it had, which others have now.
static func closed() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	result.assign(data().get("closed", []))
	return result


## Elevator stops, lowest first. Each has level, label, floor and name.
static func stops() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	result.assign(data().stops)
	if with_finale:
		return result.filter(func(stop: Dictionary) -> bool: return stop.floor != REPLACED)
	return result


## The levels of the finale, in the order they are walked. The main elevator serves
## few of them, and only at times. See Finale.is_served().
static func finale() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if with_next:
		result.assign(data().finale_next)
	var replaced := result.map(func(stop: Dictionary) -> int: return int(stop.level))
	for stop: Dictionary in data().finale:
		if int(stop.level) not in replaced:
			result.append(stop)
	return result


## Every level there is, lowest first: the stops and the finale's levels among them.
static func levels() -> Array[Dictionary]:
	var result := stops()
	if with_finale:
		result.append_array(finale())
		result.sort_custom(func(one: Dictionary, other: Dictionary) -> bool: return int(one.level) < int(other.level))
	return result


## The stops from the lobby up. Basement levels are -1, -2 and so on down.
static func stops_above_ground() -> Array[Dictionary]:
	return stops().filter(func(stop: Dictionary) -> bool: return int(stop.level) > 0)


## The stop at a level, or an empty dictionary. Also finds the finale's levels.
static func stop_at(level: int) -> Dictionary:
	_index()
	return _at.get(level, {})


## Every frame asks for stops many times, so they are not searched for each time.
## A test may add a stop.
static func _index() -> void:
	var all: Array = data().stops
	if all.size() == _counted:
		return
	_counted = all.size()
	_at.clear()
	_storeys.clear()
	for stop: Dictionary in stops() + finale():
		if not _at.has(int(stop.level)):
			_at[int(stop.level)] = stop


## What signs call a level: L, 12 or B3.
static func label_of(level: int) -> String:
	if level < 0:
		return "B%d" % -level
	return str(level) if level > 1 else "L"


## The level of the lowest storey of the floor that a level belongs to.
static func base_of(level: int) -> int:
	return level - int(stop_at(level).get("storey", 0))


## The stops of a floor's storeys, lowest first. A floor used in several places
## gives the first of them.
static func storeys(floor_id: String) -> Array[Dictionary]:
	_index()
	if not _storeys.has(floor_id):
		var result: Array[Dictionary] = []
		var all := stops() + finale()
		all.sort_custom(func(one: Dictionary, other: Dictionary) -> bool: return int(one.level) < int(other.level))
		for stop: Dictionary in all:
			if stop.floor == floor_id and int(stop.get("storey", 0)) == result.size():
				result.append(stop)
		if result.is_empty():
			for stop: Dictionary in data().finale_next: # So that its scene can be generated.
				if stop.floor == floor_id:
					result.append(stop)
			result.sort_custom(func(one: Dictionary, other: Dictionary) -> bool: return int(one.level) < int(other.level))
		if result.is_empty():
			for gone: Dictionary in closed(): # Its scene can still be generated.
				if gone.floor == floor_id:
					for storey: int in (gone.levels as Array).size():
						result.append({"floor": floor_id, "storey": storey, "level": gone.levels[storey], "closed": true})
		result.make_read_only()
		_storeys[floor_id] = result
	return _storeys[floor_id]


## How far a floor's storey is above its lowest one, in metres.
static func lift(floor_id: String, storey: int) -> float:
	var found := storeys(floor_id)
	if storey <= 0 or storey >= found.size():
		return 0.0
	if found[storey].has("closed"):
		return storey * float(data().storey_height)
	if found[storey].has("up"):
		return float(found[storey].up) - float(found[0].up)
	return elevation(int(found[storey].level)) - elevation(int(found[0].level))


## Height of a level's floor above the street, in metres. Level 1 is the lobby,
## there is no level 0, and level -1 is the first basement.
static func elevation(level: int) -> float:
	var known := stop_at(level)
	if known.has("up"):
		return float(known.up)
	if level < 0:
		return level * float(data().storey_height)
	if level <= 1:
		return 0.0
	var stop := stop_at(level)
	if stop.has("lift"):
		return elevation(base_of(level)) + float(stop.lift)
	return float(data().lobby_height) + (level - 2) * float(data().storey_height)


static func scene_path(floor_id: String) -> String:
	return "res://floors/%s/floor.tscn" % floor_id


## The floor with its baked lighting, made by scripts/bake.
static func lit_path(floor_id: String) -> String:
	return "res://floors/%s/lit.tscn" % floor_id


## A generated scene's text without the line that says what it was built from.
static func without_stamp(text: String) -> String:
	var start := text.find("\n") + 1
	if text.substr(start, STAMP.length()) != STAMP:
		return text
	return text.left(start) + text.substr(text.find("\n", start) + 1)


## The key a floor had when its light was baked, without reading the light. Only the
## editor build has this file as text.
static func baked_key(floor_id: String) -> String:
	var found := RegEx.create_from_string("metadata/bake_key = \"(\\w+)\"").search(FileAccess.get_file_as_string(lit_path(floor_id)))
	return found.get_string(1) if found != null else ""


## Changes whenever something a bake depends on does. Only the editor build has
## these files as text.
static func bake_key(floor_id: String) -> String:
	var text := ""
	for file: String in ["generated.tscn", "floor.tscn"]:
		text += without_stamp(FileAccess.get_file_as_string("res://floors/%s/%s" % [floor_id, file]))
	var scenes := RegEx.create_from_string("type=\"PackedScene\".* path=\"(res://game/[^\"]+)\"")
	# The same as one long text's md5_text(), without the long text.
	var sum := HashingContext.new()
	sum.start(HashingContext.HASH_MD5)
	sum.update(text.to_utf8_buffer())
	for found: RegExMatch in scenes.search_all(text):
		sum.update(without_stamp(FileAccess.get_file_as_string(found.get_string(1))).to_utf8_buffer())
	return sum.finish().hex_encode()
