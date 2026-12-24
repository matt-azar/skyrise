extends Prop
## Puts a book to read on a table, a chair or a stand. In floor data, `set` its `text`.

const Reader := preload("res://game/props/penthouse/library_reader.gd")

@export var text := ""
@export var title := ""
@export var cloth := "#5a1f1c"
@export var lies_open := false


func _ready() -> void:
	var reader := Reader.new()
	reader.name = "Book"
	reader.text = text
	reader.spine = title
	reader.cloth = cloth
	reader.lies_open = lies_open
	add_child(reader)
