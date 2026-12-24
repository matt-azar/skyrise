class_name RestBarTab
extends Prop
## The bar's tab book. Most of it is M. Personne's: one glass a night, always paid. The
## player's own evening is on the last page.

const LINES := 7

static var _had: Array = [] # For when there is no floor around, such as in tests.

var book: Document


## Writes down something the player had.
static func add(from: Node, what: String) -> void:
	_list(from).append(what)
	var floor_node := Personne.of(from)
	if floor_node != null:
		floor_node.tell(&"bar_tab", {"what": what})


static func _list(from: Node) -> Array:
	var floor_node := Personne.of(from)
	return (floor_node.memory.get_or_add("bar", {}) as Dictionary).get_or_add("tab", []) if floor_node != null else _had


## How many glasses M. Personne was poured by the player.
static func nights(from: Node) -> int:
	var floor_node := Personne.of(from)
	return int((floor_node.memory.get("bar", {}) as Dictionary).get("nights", 0)) if floor_node != null else 0


func _ready() -> void:
	rounded(Vector3(0.19, 0.016, 0.27), 0.004, Vector3(0, 0.008, 0), "#14464c r0.5")
	rounded(Vector3(0.178, 0.008, 0.258), 0.002, Vector3(0, 0.019, 0), "#e8e0c8 r0.9")
	tube([Vector3(0.107, 0.012, 0.09), Vector3(0.109, 0.013, -0.07)], 0.004, RestDish.GILT)
	ball(0.006, Vector3(0.109, 0.013, -0.074), RestDish.RIM)
	book = Document.new()
	book.name = "Book"
	book.text = "restaurant_bar/tab"
	book.position = Vector3(0, 0.024, 0)
	add_child(book)
	book.data = book.data.duplicate(true)
	refresh()
	var floor_node := Personne.of(self)
	if floor_node != null:
		floor_node.restored.connect(refresh)
		floor_node.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"bar_tab":
				refresh())


func refresh() -> void:
	var pages: Array = (book.data.pages as Array).slice(0, 2)
	var poured := nights(self)
	if poured > 0:
		var his: Array = (pages[1] as Array).duplicate()
		his[-1] = {"hand": "Tonight, 1 absinthe. Paid. Poured by a guest, who was kind." if poured == 1 else "%d nights, 1 absinthe each. Paid. Poured by a guest." % poured, "points": 42}
		pages[1] = his
	var tonight := _list(self)
	var page: Array = [{"title": "The guest at the bar", "center": true, "points": 54}, {"line": true}]
	if tonight.is_empty():
		page.append({"hand": "Nothing yet. No hurry.", "points": 44})
	for what: Variant in tonight.slice(maxi(tonight.size() - LINES, 0)):
		page.append({"hand": String(what), "points": 42})
	if tonight.size() > LINES:
		page.append({"small": "and %d before that" % (tonight.size() - LINES), "center": true})
	page.append({"line": true})
	page.append({"small": "Settled. M. Personne asked that it be put with his.", "center": true})
	pages.append(page)
	book.data["pages"] = pages
	book.page = mini(book.page, pages.size() - 1)
	book._draw_page()
