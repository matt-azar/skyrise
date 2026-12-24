extends Prop
## A bookcase. Most of it is scenery, but a few books on it can be read.

const EACH := 3
## Gaps left for them among the others: x, and the top of the shelf.
const GAPS: Array[Vector2] = [Vector2(-0.2, 1.767), Vector2(0.5, 1.357), Vector2(0.482, 0.947)]


func _ready() -> void:
	var books: Array = OfficeItems.data().books
	var first := OfficeItems.number_of(self) * EACH
	for i: int in EACH:
		var book := ShelfBook.new()
		book.name = "Book%d" % (i + 1)
		book.issue = books[(first + i) % books.size()].id
		book.position = Vector3(GAPS[i].x, GAPS[i].y + Magazine.PAGE.y / 2.0, 0.0)
		add_child(book)
