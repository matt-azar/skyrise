extends Node
## Makes the quick copies that are missing, for QuickScenes. Use scripts/quicken.
##   --check   Compares every copy with its text instead, down to the last value


func _ready() -> void:
	var paths: Array[String] = []
	for file: String in DirAccess.get_files_at(QuickScenes.SCENES):
		if file.get_extension() == "tscn":
			paths.append(QuickScenes.SCENES + file)
	for floor_id: String in DirAccess.get_directories_at(QuickScenes.FLOORS):
		var path := Building.scene_path(floor_id).get_base_dir().path_join("generated.tscn")
		if FileAccess.file_exists(path):
			paths.append(path)
	var began := Time.get_ticks_msec()
	var done := 0
	var bad := 0
	for path: String in paths:
		if Args.has("check"):
			if not QuickScenes.has_copy(path):
				continue
			var copy: Resource = ResourceLoader.load(QuickScenes.copy_of(path), "", ResourceLoader.CACHE_MODE_IGNORE)
			var text: Resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
			done += 1
			if _all_of(text, path) != _all_of(copy, copy.resource_path):
				bad += 1
				printerr("not the same: ", path)
		elif not QuickScenes.has_copy(path):
			done += 1
			if not QuickScenes.keep(path, load(path) as PackedScene):
				bad += 1
				printerr("no copy of ", path)
	if not Args.has("check"):
		QuickScenes.tidy(paths)
	print("%d scenes, %d %s, %d bad, %d s, %d MB of memory at most" % [paths.size(), done,
			"compared" if Args.has("check") else "copied", bad, (Time.get_ticks_msec() - began) / 1000, OS.get_static_memory_peak_usage() / 1000000])
	await get_tree().process_frame
	get_tree().quit(1 if bad > 0 else 0)


## Everything a value holds. Files of their own are only named, and what is in this one
## is written out.
func _all_of(value: Variant, home: String) -> Variant:
	if value is Resource:
		var resource := value as Resource
		if not resource.resource_path.is_empty() and not resource.resource_path.begins_with(home):
			return resource.resource_path
		var found := {"class": resource.get_class()}
		if resource is PackedScene:
			found.scene = _all_of(resource.get(&"_bundled"), home)
			return found
		for property: Dictionary in resource.get_property_list():
			if property.usage & PROPERTY_USAGE_STORAGE and property.name not in ["resource_path", "resource_scene_unique_id"]:
				found[property.name] = _all_of(resource.get(property.name), home)
		return found
	if value is Array:
		return (value as Array).map(func(item: Variant) -> Variant: return _all_of(item, home))
	if value is Dictionary:
		var found := {}
		for key: Variant in value:
			found[key] = _all_of(value[key], home)
		return found
	return [typeof(value), value]
