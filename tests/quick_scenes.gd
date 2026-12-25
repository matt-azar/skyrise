class_name QuickScenes
extends ResourceFormatLoader
## Reads the generated scenes from binary copies, which takes a fiftieth of the time
## that reading them as text does. An export makes the same copies.
##
## A copy is named after what its scene's file contains, so it is never out of date.
## A scene without a copy is read as usual and listed in `missed`.

const FOLDER := "res://.godot/test_scenes"

var _missed: Array[String] = []
var _lock := Mutex.new() # Floors are read on other threads too.


func _recognize_path(path: String, _type: StringName) -> bool:
	return path.ends_with(".tscn") and (path.begins_with("res://game/props/generated/") or path.ends_with("/generated.tscn"))


func _get_recognized_extensions() -> PackedStringArray:
	return ["tscn"]


func _handles_type(type: StringName) -> bool:
	return type == &"PackedScene"


## Godot asks this about every file.
func _get_resource_type(path: String) -> String:
	return "PackedScene" if _recognize_path(path, &"") else ""


## Returning an error makes Godot read the text itself.
func _load(path: String, _original: String, _threads: bool, _cache_mode: int) -> Variant:
	var copy := _copy_of(path)
	if FileAccess.file_exists(copy):
		var scene := ResourceLoader.load(copy, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE)
		if scene != null:
			return scene
	_lock.lock()
	_missed.append(path)
	_lock.unlock()
	return ERR_SKIP


## The scenes that had no copy since the last call.
func missed() -> Array[String]:
	_lock.lock()
	var paths := _missed
	_missed = []
	_lock.unlock()
	return paths


## Makes copies of scenes that were only just read. Scripts may change the meshes and
## materials of a scene that has been used.
func copy(paths: Array[String]) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(FOLDER))
	for path: String in paths:
		if not ResourceLoader.has_cached(path):
			continue
		var to := _copy_of(path)
		var half := "%s.%d.scn" % [to, OS.get_process_id()] # Other copies of the game may be reading.
		if ResourceSaver.save(load(path), half, ResourceSaver.FLAG_COMPRESS) == OK:
			DirAccess.rename_absolute(half, to)


func _copy_of(path: String) -> String:
	return "%s/%s-%s-%s.scn" % [FOLDER, path.get_base_dir().get_file(), path.get_file().get_basename(),
			(FileAccess.get_md5(path) + String(Engine.get_version_info().string)).md5_text()]
