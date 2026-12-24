extends Prop
## The attendance book. There are 26 children, and one more line.

const NAMES: Array[String] = ["Anouk", "Bea", "Colette", "Dana", "Edith", "Franklin", "Gus", "Hattie", "Ira", "Joanne", "Kit", "Lionel", "Marisol", "Nell", "Oscar", "Peter", "Quincy", "Rudy", "Sam", "Theo", "Una", "Vernon", "Wendell", "Xavier", "Yvonne", "Zeke"]

var _book: Document


func _ready() -> void:
	_book = Document.new()
	_book.name = "Book"
	_book.text = "school/roll"
	_book.position.y = 0.012
	add_child(_book)
	_book.used.connect(func(_player: Player) -> void: write())
	write()


## Fills in today, as it stands now.
func write() -> void:
	var school := School.of(self)
	var sat: bool = school != null and school.memory.get("sat", false)
	var rows: Array[Array] = [[], []]
	for i: int in NAMES.size():
		rows[i / 13].append([str(i + 1), NAMES[i], "went home"])
	(rows[1] as Array).append(["27", "you", "present" if not sat else "present, sitting nicely"])
	var pages: Array = []
	for half: Array in rows:
		pages.append([{"title": "Room 12        June 19"}, {"line": true}, {"columns": half}])
	(pages[1] as Array).append({"gap": 8})
	(pages[1] as Array).append({"hand": "All accounted for." if sat else "One still in the building."})
	_book.data = {"name": "the attendance book", "style": "typed", "size": [0.21, 0.29], "pages": pages}
	_book.call(&"_draw_page")
