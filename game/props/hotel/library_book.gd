extends Prop
## Puts one of the library's books on a table. In floor data, `set` its `text`.

@export var text := ""
@export var cover := "#5a1420 r0.5"
@export var thick := 0.032


func _ready() -> void:
	var book := HotelVolume.new()
	book.name = "Book"
	book.text = text
	book.cover = cover
	book.thick = thick
	add_child(book)
