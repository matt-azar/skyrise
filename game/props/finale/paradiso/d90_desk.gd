class_name D90Desk
extends Prop
## The desk that carries the book of Boethius, the eighth light. It can be read: see D90Book.

const PICTURE := "res://art/pictures/finale_d90/book.png"
const SLOPE := deg_to_rad(-52.0)


func _ready() -> void:
	var hall := D90Hall.of(self)
	var paint := hall.gold()
	hall.put("desk", paint, Vector3.ZERO, self)
	hall.put("book", paint, Vector3.ZERO, self)
	hall.put("pages", hall.painted(D90Book.PAPER, {&"page": load(PICTURE)}), Vector3.ZERO, self)
	var book := D90Book.new()
	book.name = "Book"
	book.position = Vector3(0, 1.12, 0.02)
	book.rotation.x = SLOPE
	add_child(book)
