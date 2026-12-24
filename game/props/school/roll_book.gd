extends Prop
## The attendance book for Room 12.

const NAMES: Array[String] = ["Anouk", "Bea", "Colette", "Dana", "Edith", "Franklin", "Gus", "Hattie", "Ira", "Joanne", "Kit", "Lionel", "Marisol", "Nell", "Oscar", "Peter", "Quincy", "Rudy", "Sam", "Theo", "Una", "Vernon", "Wendell", "Xavier", "Yvonne", "Zeke"]

var _book: Document


func _ready() -> void:
	_book = Document.new()
	_book.name = "Book"
	_book.text = "school/roll"
	_book.position.y = 0.012
	add_child(_book)
	var rows: Array[Array] = [[], []]
	for i: int in NAMES.size():
		rows[i / 13].append([str(i + 1), NAMES[i], "absent" if NAMES[i] == "Hattie" else "present"])
	var pages: Array = []
	for half: Array in rows:
		pages.append([{"title": "Room 12        June 19"}, {"line": true}, {"columns": half}])
	(pages[1] as Array).append({"gap": 8})
	(pages[1] as Array).append({"hand": "Hattie has the chicken pox."})
	_book.data = {"name": "the attendance book", "style": "typed", "size": [0.21, 0.29], "pages": pages}
	_book.call(&"_draw_page")
