class_name QuickScenes
extends ResourceFormatLoader
## Reads floors and props from binary copies of their generated scenes. Reading the text takes some
## 20 times as long, and is most of what a floor takes to load.
##
## The copies are in .godot, on each computer for itself. Each is named after what the
## text says, so one that is missing or out of date is never used, and the text is read
## instead. An exported game has binary scenes already and does without all this.

const SCENES := "res://game/props/generated/"
const FLOORS := "res://floors/"
const COPIES := "res://.godot/quick_scenes/"

static var _loader: QuickScenes
static var _mutex := Mutex.new()
## Where the copy of each scene asked for is or would be. Looked up once, so that a
## scene keeps the same contents for as long as the game runs.
static var _copies: Dictionary[String, String] = {}
static var _is_there: Dictionary[String, bool] = {}
static var _missed: Array[String] = []
static var _asked: Dictionary[String, int] = {} # Copies on their way, by the scene's own path.


static func start() -> void:
	if _loader == null and OS.has_feature("editor"):
		_loader = QuickScenes.new()
		ResourceLoader.add_resource_format_loader(_loader, true)


## Godot keeps loaders until it closes, and then complains of any left.
static func stop() -> void:
	if _loader != null:
		ResourceLoader.remove_resource_format_loader(_loader)
		_loader = null


static func is_wanted(path: String) -> bool:
	return path.ends_with(".tscn") and path.begins_with(SCENES) \
			or path.ends_with("/generated.tscn") and path.begins_with(FLOORS)


## The generated scenes read as text since the last call. Keep them before they are
## used, because scripts may change the meshes and materials of one in use.
static func missed() -> Array[String]:
	_mutex.lock()
	var found := _missed
	_missed = []
	_mutex.unlock()
	return found


static func copy_of(path: String) -> String:
	_mutex.lock()
	if not _copies.has(path):
		var copy := COPIES + _name(path, FileAccess.get_md5(path))
		_copies[path] = copy
		_is_there[path] = FileAccess.file_exists(copy)
	var found := _copies[path]
	_mutex.unlock()
	return found


static func has_copy(path: String) -> bool:
	copy_of(path)
	_mutex.lock()
	var found := _is_there[path]
	_mutex.unlock()
	return found


## Keeps a copy of a scene that was just read from its text. Returns false if it could not.
static func keep(path: String, scene: PackedScene) -> bool:
	if scene == null or has_copy(path):
		return scene != null
	var copy := copy_of(path)
	# Not if the file changed since, or if something it needs could not be read: that
	# would be missing from the copy for good.
	if copy != COPIES + _name(path, FileAccess.get_md5(path)):
		return false
	DirAccess.make_dir_recursive_absolute(COPIES)
	# Under another name at first, as several copies of the game may be at it.
	var part := "%s.%d.%d.part.scn" % [copy.get_basename(), OS.get_process_id(), OS.get_thread_caller_id()]
	var is_good := ResourceSaver.save(scene, part, ResourceSaver.FLAG_COMPRESS) == OK \
			and _needs(part) == _needs(path) and DirAccess.rename_absolute(part, copy) == OK
	if not is_good:
		DirAccess.remove_absolute(part)
		return false
	_mutex.lock()
	_is_there[path] = true
	_mutex.unlock()
	return true


## Removes the copies of scenes that have changed or gone. `paths` are all there are now.
static func tidy(paths: Array[String]) -> void:
	var wanted: Dictionary[String, bool] = {}
	for path: String in paths:
		wanted[copy_of(path).get_file()] = true
	for file: String in DirAccess.get_files_at(COPIES):
		if not wanted.has(file):
			DirAccess.remove_absolute(COPIES + file)


## Asks for a file on Godot's threads, or for the copy of a scene that has one. Answer
## with `take`, once for each.
##
## Going through `_load` there would have one thread wait for another that reads the copy,
## and take up other files meanwhile. Godot 4.7 can mistake that for a deadlock and read
## a file twice at once: "Another resource is loaded from path".
static func ask(path: String) -> Error:
	if _loader == null or not is_wanted(path) or ResourceLoader.has_cached(path) or not has_copy(path):
		return ResourceLoader.load_threaded_request(path)
	_mutex.lock()
	_asked[path] = _asked.get(path, 0) + 1
	_mutex.unlock()
	return ResourceLoader.load_threaded_request(copy_of(path), "PackedScene", false, ResourceLoader.CACHE_MODE_IGNORE)


## Waits for what `ask` asked for. A scene is known by its own path afterwards, as if
## its text had been read.
static func take(path: String) -> Resource:
	_mutex.lock()
	var is_copy := _asked.has(path)
	if is_copy:
		_asked[path] -= 1
		if _asked[path] == 0:
			_asked.erase(path)
	_mutex.unlock()
	if not is_copy:
		return ResourceLoader.load_threaded_get(path)
	var scene := ResourceLoader.load_threaded_get(copy_of(path))
	if scene == null or ResourceLoader.has_cached(path): # Somebody else was faster.
		return load(path)
	scene.take_over_path(path)
	return scene


static func _name(path: String, contents: String) -> String:
	return "%s.%s.%s.scn" % [path.get_base_dir().get_file(), path.get_file().get_basename(),
			(contents + String(Engine.get_version_info().string)).md5_text()]


static func _needs(path: String) -> Array[String]:
	var found: Array[String] = []
	for entry: String in ResourceLoader.get_dependencies(path):
		found.append(entry.get_slice("::", 2) if "::" in entry else entry)
	found.sort()
	return found


func _get_recognized_extensions() -> PackedStringArray:
	return ["tscn"]


func _recognize_path(path: String, _type: StringName) -> bool:
	return is_wanted(path)


func _handles_type(type: StringName) -> bool:
	return type == &"PackedScene"


## Godot asks this about every file.
func _get_resource_type(path: String) -> String:
	return "PackedScene" if is_wanted(path) else ""


## Whatever goes wrong here, Godot reads the text next.
func _load(path: String, _original_path: String, _use_sub_threads: bool, _cache_mode: int) -> Variant:
	if has_copy(path):
		var scene: Resource = ResourceLoader.load(copy_of(path), "PackedScene", ResourceLoader.CACHE_MODE_IGNORE)
		if scene != null:
			return scene
	_mutex.lock()
	_missed.append(path)
	_mutex.unlock()
	return ERR_SKIP
