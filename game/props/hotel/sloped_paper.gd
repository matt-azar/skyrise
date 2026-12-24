extends Prop
## An open book on a sloping stand.

@export var text := "hotel_ballroom/guest_book"


func _ready() -> void:
	var slope := pivot(Vector3.ZERO)
	slope.rotation.x = 0.38
	var book := Document.new()
	book.text = text
	slope.add_child(book)
