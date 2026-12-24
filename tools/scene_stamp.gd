class_name SceneStamp
## The line at the top of each generated scene that says what it was built from.
## It holds a hash of the inputs and a hash of the rest of the text. When both are
## right the scene is current, on any computer, and nobody needs to build it again.
## So the hash of the inputs may only use what is in the repository.

## Files that can change what a scene says. It only names its textures and sounds.
const FOLLOWED: Array[String] = ["gd", "tscn", "scn", "gltf", "glb", "fbx", "obj", "tres"]
## The parts of a script that decide which values a scene stores.
const DECIDING: Array[String] = ["extends", "@export", "func _init("]

var _classes: Dictionary[String, String] = {}
var _materials := DirAccess.get_files_at(Blocks.MATERIAL_DIR)
var _hashes: Dictionary[String, String] = {} # Of each file with all it depends on.
var _known_facts: Dictionary[String, String] = {}
var _quoted := RegEx.create_from_string("\"((?:[^\"\\\\]++|\\\\.)*+)\"")
var _name := RegEx.create_from_string("\\b[A-Z]\\w+")


func _init() -> void:
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		_classes[entry.class] = entry.path


## A hash of the data a scene is made from, and of what matters in every file and
## material named in that data.
func key(data: Variant) -> String:
	var parts := PackedStringArray([var_to_str(data)])
	for found: RegExMatch in _quoted.search_all(parts[0]):
		parts.append(_hash_named(found.get_string(1)))
	return "\n".join(parts).md5_text()


## A scene's text with its stamp on the second line.
static func stamped(text: String, inputs: String) -> String:
	return text.insert(text.find("\n") + 1, "%s%s as %s\n" % [Building.STAMP, inputs, text.md5_text()])


static func is_current(text: String, inputs: String) -> bool:
	return text == stamped(Building.without_stamp(text), inputs)


## Whether someone changed a scene, or it was cut short, after it was stamped.
static func is_edited(text: String) -> bool:
	var line := text.get_slice("\n", 1)
	return line.begins_with(Building.STAMP) and line.get_slice(" as ", 1) != Building.without_stamp(text).md5_text()


## The hash of a file or material with everything it depends on, or nothing if
## the word is neither.
func _hash_named(word: String) -> String:
	if not _hashes.has(word):
		var all: Array[String] = []
		if word.is_absolute_path():
			_add_link(all, word)
		elif word + ".tres" in _materials:
			_add_link(all, Blocks.MATERIAL_DIR + word + ".tres")
		var parts := PackedStringArray()
		for path: String in all: # Grows as it goes.
			parts.append(path + _facts(path).md5_text())
			for link: String in _links(path):
				_add_link(all, link)
		parts.sort()
		_hashes[word] = "\n".join(parts)
	return _hashes[word]


## Generated props are left out, because only their names are used.
func _add_link(all: Array[String], path: String) -> void:
	if path.get_extension() in FOLLOWED and path not in all and not path.begins_with(FloorGenerator.PROP_SCENES) \
			and FileAccess.file_exists(path):
		all.append(path)


## What in a file can change the text of a scene that uses it.
func _facts(path: String) -> String:
	if not _known_facts.has(path):
		_known_facts[path] = _find_facts(path)
	return _known_facts[path]


func _find_facts(path: String) -> String:
	match path.get_extension():
		"gd":
			return _deciding_lines(FileAccess.get_file_as_string(path))
		"tres": # Walls that can be seen through hide nothing behind them.
			var lines := FileAccess.get_file_as_string(path).split("\n")
			return lines[0].get_slice(" uid=", 0) + "".join(Array(lines).filter(func(line: String) -> bool:
				return line.begins_with("transparency")))
	return FileAccess.get_md5(path)


static func _deciding_lines(code: String) -> String:
	var kept := PackedStringArray()
	var keeping := false
	for line: String in code.split("\n"):
		if line.is_empty() or line[0] == "#":
			continue
		if line[0] not in "\t )]}":
			keeping = DECIDING.any(func(start: String) -> bool: return line.begins_with(start))
		if keeping:
			kept.append(line)
	return "\n".join(kept)


func _links(path: String) -> PackedStringArray:
	var links := PackedStringArray()
	match path.get_extension():
		"gd":
			var code := _facts(path)
			for word: RegExMatch in _name.search_all(code):
				links.append(_classes.get(word.get_string(), ""))
			for word: RegExMatch in _quoted.search_all(code):
				links.append(word.get_string(1))
		"tscn", "scn":
			for link: String in ResourceLoader.get_dependencies(path):
				var file := link.get_slice("::", 2) if "::" in link else link
				if file.get_extension() != "tres": # Named, not looked into.
					links.append(file)
	return links
