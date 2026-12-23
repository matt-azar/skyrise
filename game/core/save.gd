extends Node
## One automatic save, written as JSON.
##
## `data` holds plain sections: player, floors, stations and facts. The file is
## written beside the old one and then renamed, so a crash cannot truncate it.

const VERSION := 1

var directory := "user://"
var data: Dictionary = {}


func _ready() -> void:
	directory = Args.value("save-dir", directory)
	reset()


func path() -> String:
	return directory.path_join("save.json")


func reset() -> void:
	data = {"version": VERSION, "player": {}, "floors": {}, "stations": {}, "facts": {}}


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
	data.merge(json.data, true)
	Facts.restore(section("facts"))
	return true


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
