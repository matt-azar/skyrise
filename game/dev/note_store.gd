class_name NoteStore
extends RefCounted
## Dev notes on disk, one folder each: note.json, marked.jpg and clean.jpg.
##
## They live in dev_notes/ in the project, which git ignores because the
## repository is public. scripts/notes reads the same files and syncs them
## privately with Matt's other computers.

var directory := "res://dev_notes"


func _init() -> void:
	if Args.has("save-dir"): # Automated runs keep out of the real notes.
		directory = Args.value("save-dir").path_join("dev_notes")
	directory = ProjectSettings.globalize_path(directory)


## Exchanges notes with the other computers in the background.
func sync() -> void:
	if not Args.has("save-dir"):
		OS.create_process(ProjectSettings.globalize_path("res://scripts/notes"), ["sync"])


## Every note, oldest first.
func all() -> Array[Dictionary]:
	var notes: Array[Dictionary] = []
	for folder: String in DirAccess.get_directories_at(directory) if DirAccess.dir_exists_absolute(directory) else PackedStringArray():
		var path := folder_of(folder).path_join("note.json")
		if FileAccess.file_exists(path):
			var note := Building.read_json(path)
			if note.has("id"):
				_follow_moves(note)
				notes.append(note)
	notes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.written < b.written)
	return notes


## A note about a floor that has changed place goes with it.
static func _follow_moves(note: Dictionary) -> void:
	for move: Dictionary in Building.moved():
		if note.get("floor") == move.floor and int(note.level) == int(move.from):
			note["floor"] = move.now
			note["level"] = move.to


func open_on(level: int) -> Array[Dictionary]:
	return all().filter(func(note: Dictionary) -> bool:
		return note.status == "open" and int(note.level) == level)


func folder_of(id: String) -> String:
	return directory.path_join(id)


## Ids name the computer, such as dellpc-3, so two computers never clash.
func next_id() -> String:
	var host := _host()
	var number := 1
	while DirAccess.dir_exists_absolute(folder_of("%s-%d" % [host, number])):
		number += 1
	return "%s-%d" % [host, number]


func write(note: Dictionary) -> bool:
	var folder := folder_of(note.id)
	DirAccess.make_dir_recursive_absolute(folder)
	var ignore := directory.path_join(".gdignore")
	if not FileAccess.file_exists(ignore):
		FileAccess.open(ignore, FileAccess.WRITE).close()
	var path := folder.path_join("note.json")
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null or not file.store_string(JSON.stringify(note, "  ", false) + "\n"):
		push_error("Cannot write %s" % path)
		return false
	file.close()
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


func write_picture(id: String, picture_name: String, image: Image) -> void:
	if image == null or image.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(folder_of(id))
	image.save_jpg(folder_of(id).path_join(picture_name + ".jpg"), 0.9)


func _host() -> String:
	var host := OS.get_environment("COMPUTERNAME")
	if FileAccess.file_exists("/etc/hostname"):
		host = FileAccess.open("/etc/hostname", FileAccess.READ).get_line()
	host = RegEx.create_from_string("[^a-z0-9]+").sub(host.to_lower(), "", true)
	return host if not host.is_empty() else "pc"
