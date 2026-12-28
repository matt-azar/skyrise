extends Node
## One automatic save, written as JSON.
##
## `data` holds plain sections: player, floors, stations and facts. The file is
## written beside the old one and then renamed, so a crash cannot truncate it.

const VERSION := 1

var directory := "user://"
var data: Dictionary = {}


func _ready() -> void:
	# Trying out the finale leaves the real game alone.
	directory = Args.value("save-dir", ("user://finale_next" if Args.has("next") else "user://finale") if Args.has("finale") else directory)
	reset()


func path() -> String:
	return directory.path_join("save.json")


func reset() -> void:
	data = {"version": VERSION, "player": {}, "floors": {}, "stations": {}, "facts": {},
			"moved": Building.moved().map(func(move: Dictionary) -> String: return move.floor)
			+ Building.moved().map(func(move: Dictionary) -> String: return _visits_of(move))
			+ Building.closed().map(func(gone: Dictionary) -> String: return gone.floor)}


func section(id: String) -> Dictionary:
	return data.get_or_add(id, {})


## Loads the save. Returns false and starts fresh if there is none to use.
func read() -> bool:
	reset()
	if not FileAccess.file_exists(path()):
		return false
	var json := JSON.new()
	var good := json.parse(FileAccess.get_file_as_string(path())) == OK and _valid(json.data)
	if not good:
		# Keep the unreadable file so nothing is lost, then start again.
		push_warning("Save could not be read. Kept as %s.bad" % path())
		DirAccess.rename_absolute(path(), path() + ".bad")
		return false
	data.erase("moved")
	data.merge(json.data, true)
	_follow_moves()
	_forget_closed()
	Facts.restore(section("facts"))
	return true


## Takes what was saved on a floor along when the floor has changed place.
func _follow_moves() -> void:
	var done: Array = data.get_or_add("moved", [])
	for move: Dictionary in Building.moved():
		_move_visits(move, done)
		if move.floor in done:
			continue
		done.append(move.floor)
		var from := str(int(move.from))
		var to := str(int(move.to))
		var floors := section("floors")
		if floors.has(from):
			floors[to] = floors[from]
			floors.erase(from)
		var stations := section("stations")
		for key: String in stations.keys():
			if key.begins_with(from + "/"):
				stations[to + key.trim_prefix(from)] = stations[key]
				stations.erase(key)
		var player := section("player")
		if int(player.get("level", 0)) == int(move.from):
			player["level"] = int(move.to)


## Whoever had been on a floor that closed has not been on the levels that came in its
## place. A player who was there wakes in the lobby.
func _forget_closed() -> void:
	var done: Array = data.moved
	for gone: Dictionary in Building.closed():
		if gone.floor in done:
			continue
		done.append(gone.floor)
		if section("facts").has("finale:open"): # Kept by somebody who tried the finale before it opened.
			continue
		for level: Variant in gone.levels:
			section("facts").erase("floor_entered:%d" % int(level))
			section("floors").erase(str(int(level)))
			for key: String in section("stations").keys():
				if key.begins_with("%d/" % int(level)):
					section("stations").erase(key)
			if int(section("player").get("level", 0)) == int(level):
				data["player"] = {"level": 1, "in_elevator": true}


## Moves the count of visits too, or the floor that comes to the old level would
## seem visited. Listed as done by itself, because older saves moved without it.
func _move_visits(move: Dictionary, done: Array) -> void:
	if _visits_of(move) in done:
		return
	done.append(_visits_of(move))
	var facts := section("facts")
	var from := "floor_entered:%d" % int(move.from)
	var to := "floor_entered:%d" % int(move.to)
	if facts.has(from):
		if facts.has(to):
			facts[to].value = int(facts[to].value) + int(facts[from].value)
		else:
			facts[to] = facts[from]
		facts.erase(from)


func _visits_of(move: Dictionary) -> String:
	return "%s visits" % move.floor


func write() -> bool:
	data["facts"] = Facts.capture()
	DirAccess.make_dir_recursive_absolute(directory)
	var temporary := path() + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write %s: %s" % [temporary, error_string(FileAccess.get_open_error())])
		return false
	var stored := file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if not stored:
		push_error("Cannot write %s" % temporary)
		return false
	return DirAccess.rename_absolute(temporary, path()) == OK


func _valid(candidate: Variant) -> bool:
	if not candidate is Dictionary or int(candidate.get("version", 0)) != VERSION:
		return false
	for id: String in ["player", "floors", "stations", "facts"]:
		if not candidate.get(id, {}) is Dictionary:
			return false
	return true
