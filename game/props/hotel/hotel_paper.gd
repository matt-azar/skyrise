class_name HotelStoryPaper
extends Document
## A document that can hold pictures and can be written on while the game runs.
##
## Besides the usual blocks, a page may have
## {"picture": "album.jpg", "cells": [5, 2], "cell": [0, 1], "at": [64, 90], "wide": 670},
## measured in the page's 800 dots.

## Written instead of taken from a file, in the same form.
var made: Dictionary = {}


## Reads the same page from a dictionary instead of data/documents.
static func of(pages: Dictionary) -> HotelStoryPaper:
	var paper := HotelStoryPaper.new()
	paper.made = pages
	return paper


func _ready() -> void:
	if not made.is_empty():
		var id := "p%d" % get_instance_id()
		(_files.get_or_add("hotel_made", {}) as Dictionary)[id] = made
		text = "hotel_made/" + id
	super()


func use(by: Player) -> void:
	super(by)
	if player != null:
		hint = "[A] [D]  Turn pages" if (data.pages as Array).size() > 1 else ""
		player.hint_changed.emit(hint)


func rewrite(pages: Dictionary) -> void:
	data = pages
	made = pages
	page = mini(page, (data.pages as Array).size() - 1)
	if is_node_ready():
		_draw_page()


func _draw_page() -> void:
	super()
	var sheet := _sheet.get_child(_sheet.get_child_count() - 1)
	for block: Dictionary in data.pages[page]:
		if not block.has("picture"):
			continue
		var whole := load(HotelStory.PICTURES + String(block.picture)) as Texture2D
		var cells: Array = block.get("cells", [1, 1])
		var cell: Array = block.get("cell", [0, 0])
		var shape := Vector2(whole.get_width() / float(cells[0]), whole.get_height() / float(cells[1]))
		var cut := AtlasTexture.new()
		cut.atlas = whole
		cut.region = Rect2(Vector2(cell[0], cell[1]) * shape, shape)
		var picture := TextureRect.new()
		picture.texture = cut
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.position = Vector2(block.at[0], block.at[1])
		picture.size = Vector2(block.wide, float(block.wide) * shape.y / shape.x)
		sheet.add_child(picture)


func _exit_tree() -> void:
	super()
	if not made.is_empty() and _files.has("hotel_made"):
		(_files["hotel_made"] as Dictionary).erase(text.get_slice("/", 1))
