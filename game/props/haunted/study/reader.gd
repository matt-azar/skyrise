class_name HauntedStudyReader
extends "res://game/props/penthouse/library_reader.gd"
## A book to read whose pages may hold pictures: a block {"image": "plate_island"}
## shows that picture from art/textures/haunted_study.


func _picture(page: int) -> ViewportTexture:
	var is_new := not _sheets.has(page)
	var texture := super(page)
	if is_new:
		var column := (_sheets[page].get_child(0) as DocumentPage).column
		var blocks: Array = data.pages[page]
		for i: int in blocks.size():
			var name_of := String((blocks[i] as Dictionary).get("image", ""))
			if name_of.is_empty():
				continue
			var picture := TextureRect.new()
			picture.texture = load(HauntedStudy.ART + name_of + ".jpg") as Texture2D
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
			picture.custom_minimum_size = Vector2(672, 540)
			column.add_child(picture)
			column.move_child(picture, mini(i, column.get_child_count() - 1))
	return texture
