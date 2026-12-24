class_name HotelBarTab
extends Prop
## The tab book on the bar. It lists what the player has had tonight, after
## several things it says they had before they came.

const BEFORE: Array[Array] = [
	["Sunday", "The Usual"], ["Monday", "The Usual"], ["Tuesday", "The Usual, two"],
	["Wednesday", "Water. Asked for the stairs"], ["Thursday", "The Usual"],
]
const LINES := 7 # Fit on a page.

static var _had: Array = [] # For when there is no hotel around, such as in tests.

var book: Document


## Writes down something the player ate or drank at the bar.
static func add(from: Node, what: String) -> void:
	var list := had(from)
	list.append(what)
	var hotel := Hotel.of(from)
	if hotel != null:
		hotel.tell(&"bar_tab", {"what": what})


static func had(from: Node) -> Array:
	var hotel := Hotel.of(from)
	return hotel.memory.get_or_add("bar_tab", []) if hotel != null else _had


func _ready() -> void:
	rounded(Vector3(0.19, 0.016, 0.27), 0.004, Vector3(0, 0.008, 0), "#1f3a30 r0.5")
	rounded(Vector3(0.178, 0.008, 0.258), 0.002, Vector3(0, 0.019, 0), "#e8e0c8 r0.9")
	tube([Vector3(0.105, 0.012, 0.08), Vector3(0.108, 0.013, -0.06)], 0.004, "hotel_gold")
	book = Document.new()
	book.name = "Book"
	book.text = "hotel_bar/tab"
	book.position = Vector3(0, 0.025, 0)
	add_child(book)
	book.data = book.data.duplicate(true)
	refresh()
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.restored.connect(refresh)
		hotel.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what in [&"bar_tab", &"dinner_served"]:
				refresh())


func refresh() -> void:
	var first: Array = [{"title": "Your tab", "center": true, "points": 62}, {"line": true}]
	for entry: Array in BEFORE:
		first.append({"small": entry[0]})
		first.append({"hand": entry[1], "points": 44})
	var pages: Array = [first]
	var tonight := had(self)
	var from := 0
	while from < maxi(tonight.size(), 1):
		var page: Array = [{"title": "Tonight" if from == 0 else "Tonight, still", "center": true, "points": 62}, {"line": true}]
		if tonight.is_empty():
			page.append({"hand": "Nothing yet. Early.", "points": 44})
		for i: int in range(from, mini(from + LINES, tonight.size())):
			page.append({"hand": String(tonight[i]), "points": 42})
		from += LINES
		if from >= tonight.size():
			page.append({"line": true})
			page.append({"small": "Settled in advance. Please don't leave anything for the staff.", "center": true})
		pages.append(page)
	book.data["pages"] = pages
	book.page = mini(book.page, pages.size() - 1)
	book._draw_page()
