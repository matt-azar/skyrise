extends SceneTree
## Packs what tools/finale/land/p92_eagle.py wrote in out/p92 into art/models/finale_p92, as the pictures
## and numbers that game/props/finale/paradiso/p92_*.gd read. Works without a graphics card.
##
##   godot --headless --path . --script tools/finale/p92_pack.gd

const FROM := "res://out/p92/%s"
const TO := "res://art/models/finale_p92/%s.res"
const ACROSS := 512


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/models/finale_p92"))
	var about: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FROM % "eagle.json"))
	_places("poses", int(about.points), int(about.frames))
	_places("birds", int(about.birds), int(about.frames))
	_places("letter", int(about.birds), 1)
	_places("rest", int(about.birds), 1)
	# Eight numbers for each point of the mesh, and three corners for each triangle.
	var each := FileAccess.get_file_as_bytes(FROM % "each.bin")
	var rows := ceili(each.size() / 16.0 / ACROSS)
	each.resize(rows * ACROSS * 16)
	_save("each", Image.create_from_data(ACROSS, rows, false, Image.FORMAT_RGBAF, each), Image.FORMAT_RGBAH)
	var tris := FileAccess.get_file_as_bytes(FROM % "tris.bin").to_int32_array()
	var flat := PackedFloat32Array()
	for i: int in tris.size():
		flat.append(tris[i])
	rows = ceili(flat.size() / float(ACROSS))
	flat.resize(rows * ACROSS)
	_save("tris", Image.create_from_data(ACROSS, rows, false, Image.FORMAT_RF, flat.to_byte_array()), Image.FORMAT_RF)
	quit()


func _places(id: String, count: int, frames: int) -> void:
	var from := FileAccess.get_file_as_bytes(FROM % (id + ".bin")).to_float32_array()
	var deep := ceili(count / float(ACROSS))
	var to := PackedFloat32Array()
	to.resize(ACROSS * deep * frames * 4)
	for frame: int in frames:
		for i: int in count:
			for axis: int in 3:
				to[(frame * deep * ACROSS + i) * 4 + axis] = from[(frame * count + i) * 3 + axis]
	_save(id, Image.create_from_data(ACROSS, deep * frames, false, Image.FORMAT_RGBAF, to.to_byte_array()), Image.FORMAT_RGBAH)


func _save(id: String, image: Image, format: Image.Format) -> void:
	image.convert(format)
	print(id, "  ", image.get_size(), "  ", error_string(ResourceSaver.save(image, TO % id, ResourceSaver.FLAG_COMPRESS)))
