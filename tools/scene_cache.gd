class_name SceneCache
## Remembers what each generated scene was made from, so the generator can skip
## the ones whose inputs are the same. It keeps no scenes, only a hash of the
## inputs and a hash of the right text. A scene counts as current only if its file
## still has that text, so one that was edited or not regenerated is always found.

const PATH := "res://.godot/skyrise-generated.json"
const GENERATOR := "res://tools/floor_generator.gd"
const TEXEL := "rendering/lightmapping/primitive_meshes/texel_size"
## Files that can change what a scene says. It only names its textures and sounds.
const FOLLOWED: Array[String] = ["gd", "tscn", "scn", "gltf", "glb", "fbx", "obj"]

var _known: Dictionary = {} # Scene path to [hash of its inputs, hash of its text].
var _always := "" # What every scene depends on.
var _classes: Dictionary[String, String] = {}
var _hashes: Dictionary[String, String] = {} # Of each file with all it depends on.
var _own: Dictionary[String, String] = {} # Of each file alone.
var _links: Dictionary[String, PackedStringArray] = {}
var _quoted := RegEx.create_from_string("\"((?:[^\"\\\\]++|\\\\.)*+)\"")
var _name := RegEx.create_from_string("\\b[A-Z]\\w+")


func _init() -> void:
	if FileAccess.file_exists(PATH):
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(PATH)) == OK and json.data is Dictionary:
			_known = json.data
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		_classes[entry.class] = entry.path
	_always = "%s %s %s %s" % [Engine.get_version_info().string, Engine.get_version_info().hash,
			ProjectSettings.get_setting(TEXEL), _hash_named(GENERATOR)]
	_always += _hash_all_named(FileAccess.get_file_as_string(GENERATOR))


## A hash of the data a scene is made from, of every file and material named in
## that data, and of the generator and engine.
func key(data: Variant) -> String:
	var text := var_to_str(data)
	return (_always + text + _hash_all_named(text)).md5_text()


func is_current(path: String, inputs: String) -> bool:
	return _known.get(path) == [inputs, FileAccess.get_md5(path)]


func remember(path: String, inputs: String, text: String) -> void:
	_known[path] = [inputs, text.md5_text()]


## Makes the next build ignore everything remembered.
func clear() -> void:
	_known.clear()


## Call this after writing a scene that others may use.
func files_changed() -> void:
	_hashes.clear()
	_own.clear()
	_links.clear()


func save() -> void:
	for path: String in _known.keys():
		if not path.begins_with("res://"): # Tests build elsewhere.
			_known.erase(path)
	# Moved into place, because several tests can do this at once.
	var temporary := "%s.%d" % [PATH, OS.get_process_id()]
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	file.store_string(JSON.stringify(_known, "\t"))
	file.close()
	DirAccess.rename_absolute(temporary, PATH)


func _hash_all_named(text: String) -> String:
	var parts := PackedStringArray()
	for found: RegExMatch in _quoted.search_all(text):
		parts.append(_hash_named(found.get_string(1)))
	return "".join(parts)


## The hash of a file or material with everything it depends on, or nothing if
## the word is neither.
func _hash_named(word: String) -> String:
	if not _hashes.has(word):
		var path := word if word.is_absolute_path() else Blocks.MATERIAL_DIR + word + ".tres"
		var parts := PackedStringArray()
		# Not the data files the generator names: each scene has its own part of those.
		if path.get_extension() in FOLLOWED + ["tres"] and FileAccess.file_exists(path):
			var all: Array[String] = [path]
			for file: String in all: # Grows as it goes.
				parts.append(_hash_alone(file))
				for link: String in _links_of(file):
					if link not in all:
						all.append(link)
		_hashes[word] = "".join(parts)
	return _hashes[word]


func _hash_alone(path: String) -> String:
	if not _own.has(path):
		_own[path] = path + FileAccess.get_md5(path)
		if FileAccess.file_exists(path + ".import"):
			_own[path] += FileAccess.get_md5(path + ".import")
	return _own[path]


func _links_of(path: String) -> PackedStringArray:
	if not _links.has(path):
		var found := PackedStringArray()
		if path.get_extension() == "gd":
			var code := FileAccess.get_file_as_string(path)
			for word: RegExMatch in _name.search_all(code):
				found.append(_classes.get(word.get_string(), ""))
			for word: RegExMatch in _quoted.search_all(code):
				found.append(word.get_string(1))
		else:
			for link: String in ResourceLoader.get_dependencies(path):
				found.append(link.get_slice("::", 2) if "::" in link else link)
		var links := PackedStringArray()
		for link: String in found:
			if link.get_extension() in FOLLOWED and link not in links and FileAccess.file_exists(link):
				links.append(link)
		_links[path] = links
	return _links[path]
