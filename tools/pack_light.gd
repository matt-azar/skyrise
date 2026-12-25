extends SceneTree
## Stores baked light the way the graphics card reads it, for scripts/pack_light.
##
## Godot bakes into light.exr, which is large and slow to import on every computer.
## This compresses it once, as BC6H, into light.res, which needs no import, points
## light.lmbake at that and removes light.exr.
##
## It needs a renderer: without one Godot saves light.lmbake with half of it missing.


func _init() -> void:
	# The graphics card compresses faster but leaves errors half as large again.
	ProjectSettings.set_setting("rendering/textures/vram_compression/compress_with_gpu", false)
	_run.call_deferred()


func _run() -> void:
	var failures := 0
	if DisplayServer.get_name() == "headless":
		printerr("pack_light: this needs a display, so run scripts/pack_light")
		quit(1)
		return
	for id: String in OS.get_cmdline_user_args():
		var started := Time.get_ticks_msec()
		var error := _pack("res://floors/%s/" % id)
		if error.is_empty():
			print("packed %s in %.0f s" % [id, (Time.get_ticks_msec() - started) / 1000.0])
		else:
			failures += 1
			printerr("pack_light: %s: %s" % [id, error])
	quit(1 if failures > 0 else 0)


func _pack(folder: String) -> String:
	var source := folder + "light.exr"
	var settings := ConfigFile.new()
	if settings.load(source + ".import") != OK:
		return "there is no imported light.exr"
	var data := load(folder + "light.lmbake") as LightmapGIData
	if data == null or data.lightmap_textures.size() != 1 or data.lightmap_textures[0].resource_path != source:
		return "light.lmbake does not use light.exr"
	var users := data.get_user_count()
	var picture := Image.load_from_file(source)
	var count := int(settings.get_value("params", "slices/vertical"))
	var size := Vector2i(picture.get_width(), picture.get_height() / count)
	if users == 0 or size != Vector2i(data.lightmap_textures[0].get_width(), data.lightmap_textures[0].get_height()):
		return "light.exr and light.lmbake do not fit together"
	var mended := _mend(picture)
	if mended > 0:
		print("mended %d broken pixels" % mended)
	var layers: Array[Image] = []
	for i: int in count:
		var layer := picture.get_region(Rect2i(Vector2i(0, i * size.y), size))
		if layer.compress_from_channels(Image.COMPRESS_BPTC, Image.USED_CHANNELS_RGB) != OK or layer.get_format() != Image.FORMAT_BPTC_RGBFU:
			return "the light could not be compressed"
		layers.append(layer)
	var packed := Texture2DArray.new()
	if packed.create_from_images(layers) != OK or ResourceSaver.save(packed, folder + "light.res", ResourceSaver.FLAG_COMPRESS) != OK:
		return "could not save light.res"
	packed.take_over_path(folder + "light.res")
	var textures: Array[TextureLayered] = [packed]
	data.lightmap_textures = textures
	if data.get_user_count() != users or ResourceSaver.save(data, folder + "light.lmbake") != OK:
		return "could not save light.lmbake"
	if not _forget_id(folder + "lit.tscn"):
		return "could not save lit.tscn"
	for file: String in settings.get_value("deps", "dest_files", []):
		DirAccess.remove_absolute(file)
	DirAccess.remove_absolute(source)
	DirAccess.remove_absolute(source + ".import")
	return ""


## Saving light.lmbake here leaves out the id that lit.tscn knows it by, and Godot
## would warn of that on every ride. The path alone is enough to find it.
func _forget_id(path: String) -> bool:
	var id := RegEx.create_from_string("(type=\"LightmapGIData\") uid=\"[^\"]*\"")
	var text := id.sub(FileAccess.get_file_as_string(path), "$1")
	var file := FileAccess.open(path, FileAccess.WRITE)
	return file != null and file.store_string(text)


## A bake now and then leaves pixels that are not numbers. They show as black or
## glaring patches, so this fills them in from the good ones around them.
func _mend(image: Image) -> int:
	var found := false
	for word: int in image.get_data().to_int32_array(): # Two half floats in each.
		if (word & 0x7c00) == 0x7c00 or (word & 0x7c000000) == 0x7c000000:
			found = true
			break
	if not found:
		return 0
	var broken: Dictionary[Vector2i, bool] = {}
	for y: int in image.get_height():
		for x: int in image.get_width():
			var color := image.get_pixel(x, y)
			if not (is_finite(color.r) and is_finite(color.g) and is_finite(color.b)):
				broken[Vector2i(x, y)] = true
	var count := broken.size()
	var whole := Rect2i(Vector2i.ZERO, image.get_size())
	while not broken.is_empty():
		var filled: Dictionary[Vector2i, Color] = {}
		for at: Vector2i in broken:
			var sum := Color(0, 0, 0, 0)
			var near := 0
			for dy: int in [-1, 0, 1]:
				for dx: int in [-1, 0, 1]:
					var beside := at + Vector2i(dx, dy)
					if whole.has_point(beside) and not broken.has(beside):
						sum += image.get_pixelv(beside)
						near += 1
			if near > 0:
				filled[at] = sum / near
		if filled.is_empty():
			break
		for at: Vector2i in filled:
			image.set_pixelv(at, filled[at])
			broken.erase(at)
	return count
