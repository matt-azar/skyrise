extends Prop
## A music stand with a page on it.

const Sheet := preload("res://game/props/penthouse/listening_sheet.gd")


func _ready() -> void:
	var page := Sheet.new()
	page.name = "Sheet"
	page.text = "penthouse_listening/dinner_sheet"
	page.lying = false
	page.position = Vector3(0, 1.17, 0.022)
	page.rotation.x = deg_to_rad(-22)
	add_child(page)
