extends Prop
## The reservation book. One guest is in it every night since the opening. The last page
## shows how the player has seated tonight.

const PAGE := Vector2(0.23, 0.3)
const LEFT := ["Opening night", "M. Personne, one\nTable 7, eight o'clock", "Everybody else, forty-one\nAll the other tables"]

var _paper: HotelStoryPaper


func _ready() -> void:
	var book := pivot(Vector3(0, 0.03, 0.0))
	book.rotation.x = 0.17
	rounded(Vector3(PAGE.x * 2 + 0.03, 0.01, PAGE.y + 0.025), 0.004, Vector3(0, -0.012, 0), "#14565c r0.5", book)
	for side: float in [-1.0, 1.0]:
		box(Vector3(PAGE.x, 0.014, PAGE.y), Vector3(side * PAGE.x / 2.0, 0, 0), "#e6dcc2 r0.9", book)
	box(Vector3(0.008, 0.001, 0.08), Vector3(0.004, 0.002, PAGE.y / 2.0 + 0.03), "#4b2440 r0.6", book)
	rounded(Vector3(0.36, 0.045, 0.04), 0.01, Vector3(0, -0.03, -0.12), "rest_wood_loose", book)
	var pen := pivot(Vector3(0.2, 0.022, 0.19))
	pen.rotation = Vector3(0, 0.5, PI / 2.0)
	lathe([Vector2(0, -0.08), Vector2(0.004, -0.06), Vector2(0.005, 0.02), Vector2(0.0025, 0.09), Vector2(0, 0.092)], Vector3.ZERO, "#1d1a18 r0.3", pen)
	for i: int in LEFT.size():
		var label := words(LEFT[i], [0.026, 0.02, 0.02][i], Vector3(-PAGE.x / 2.0, 0.0078, [-0.11, -0.045, 0.045][i]), Color("14565c") if i == 0 else Color("25356b"), "script" if i == 0 else "hand", book)
		label.rotation.x = -PI / 2.0
	_paper = HotelStoryPaper.of(_pages({}))
	_paper.title = "the reservation book"
	_paper.position = Vector3(PAGE.x / 2.0, 0.0075, 0)
	book.add_child(_paper)
	var restaurant := Personne.of(self)
	if restaurant != null:
		restaurant.restored.connect(_write)
		restaurant.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"seated":
				_write())
	Blocks.light_from_probes(self)


func _write() -> void:
	var restaurant := Personne.of(self)
	_paper.rewrite(_pages(restaurant.memory.get("seating", {})))


func _pages(seating: Dictionary) -> Dictionary:
	var book := Document.find("restaurant_foyer/book").duplicate(true)
	var tonight: Array = [{"title": "Tonight", "center": true, "points": 60}, {"line": true}]
	if seating.is_empty():
		tonight.append({"hand": "Eight parties have asked. See the plan over the desk.", "points": 44})
	for id: String in seating:
		tonight.append({"hand": "%s, %d. Table %d" % [RestFoyerSeating.party(id).name, int(RestFoyerSeating.party(id).guests), int(seating[id])], "points": 42})
	tonight.append({"hand": "M. Personne, 1. Table 7", "points": 42, "color": "14565c"})
	(book.pages as Array).append(tonight)
	return book
