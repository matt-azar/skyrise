extends SceneTree
## Packs what p85_trees.py, p85_places.py and p85_sun.py left in out/p85 into art/models/finale_p85.
##   godot --headless --path . --script res://tools/finale/p85_pack.gd

const FROM := "res://out/p85"
const TO := "res://art/models/finale_p85/%s.res"


func _init() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/finale/p85.json"))
	for file: String in DirAccess.get_files_at(FROM):
		if file.get_extension() != "bin":
			continue
		var bytes := FileAccess.get_file_as_bytes(FROM.path_join(file))
		var made: Resource
		if file.begins_with("sun"):
			var box: Array = data["sun_grown" if file == "sun_grown.bin" else "sun_map"]
			made = Image.create_from_data(int(box[2]), int(box[3]), false, Image.FORMAT_RH, bytes)
		else:
			var cloud := P85Cloud.new()
			cloud.buffer = bytes.to_float32_array()
			made = cloud
		var path := TO % file.get_basename()
		ResourceSaver.save(made, path, ResourceSaver.FLAG_COMPRESS)
		print(path, " ", FileAccess.open(path, FileAccess.READ).get_length() / 1024, " KB")
	quit()
