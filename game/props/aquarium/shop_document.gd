class_name PictureDocument
extends Document
## A document whose pages can also hold drawings: {"picture": "map_5"}. A
## picture fills the page behind the words.


func _draw_page() -> void:
	super()
	for block: Dictionary in data.pages[page]:
		if not block.has("picture"):
			continue
		var id := String(block.picture)
		var sheet := _sheet.get_child(_sheet.get_child_count() - 1) as Control
		var back := Control.new()
		back.size = DocumentPage.pixels(data)
		back.show_behind_parent = false
		back.draw.connect(func() -> void: ShopScenes.draw(back, id, Rect2(Vector2.ZERO, back.size)))
		sheet.add_child(back)
		sheet.move_child(back, 0)


## Puts one anywhere in a prop.
static func place(parent: Node3D, id: String, at: Transform3D, standing := false) -> PictureDocument:
	var made := PictureDocument.new()
	made.text = id
	made.lying = not standing
	made.transform = at
	parent.add_child(made)
	return made
