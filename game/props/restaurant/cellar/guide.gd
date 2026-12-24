class_name RestCellarGuide
extends Prop
## The office bookcase, with every volume of the Guide since 1900. One lies open on the ledge.
## Taking down a volume opens it there. The third star adds a page.

const YEARS: Array[String] = ["1900", "1901", "1904", "1908", "1914", "1919", "1927", "1936", "1951", "1968", "1983", "2004"]
const LEDGE := Vector3(0.0, 0.985, 0.2)
const ROW := Vector3(-0.0, 1.13, -0.02)

var book: Document

var _backs: Array[Node3D] = []
var _out := -1


func _ready() -> void:
	book = Document.new()
	book.name = "Guide"
	book.text = "restaurant_cellar/guide"
	book.position = LEDGE + Vector3(0, 0.022, 0)
	add_child(book)
	rounded(Vector3(0.44, 0.012, 0.3), 0.004, LEDGE + Vector3(0, 0.006, 0), "#14565c r0.5")
	rounded(Vector3(0.21, 0.012, 0.285), 0.003, LEDGE + Vector3(0, 0.014, 0), "#efe8d6 r0.9")
	rounded(Vector3(0.2, 0.01, 0.285), 0.003, LEDGE + Vector3(-0.21, 0.014, 0), "#efe8d6 r0.9").position.x = -0.1
	book.position.x = 0.0
	for i: int in YEARS.size():
		var x := ROW.x + (i - (YEARS.size() - 1) / 2.0) * 0.085
		var back := pivot(Vector3(x, ROW.y + 0.13, ROW.z))
		rounded(Vector3(0.066, 0.26, 0.17), 0.006, Vector3.ZERO, "#14565c r0.5", back)
		for y: float in [0.095, 0.045, -0.105]:
			box(Vector3(0.0665, 0.005, 0.002), Vector3(0, y, 0.0852), "#b08a45 r0.34 m0.85", back)
		var year := words(YEARS[i], 0.034, Vector3(0, -0.03, 0.0862), Color("e8c98a"), "serif_bold", back)
		year.rotation.z = -PI / 2.0
		year.visibility_range_end = 8.0
		_backs.append(back)
		handle("Take down the Guide of " + YEARS[i], Vector3(0.082, 0.27, 0.05), Vector3(0, 0, 0.07), func(player: Player) -> void: take_down(i, player), back)
	book.finished.connect(_put_back)
	var home := Personne.of(self)
	if home != null:
		home.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"star":
				_add_star())
		FloorManager.when_complete(func() -> void:
			if home.has_star():
				_add_star())


func take_down(which: int, player: Player) -> void:
	_put_back()
	_out = which
	sound("mall_book_slide", _backs[which].position, -10.0)
	create_tween().tween_property(_backs[which], ^"position:z", ROW.z + 0.06, 0.2)
	book.page = which
	book._draw_page()
	book.use(player)


func _put_back() -> void:
	if _out >= 0:
		create_tween().tween_property(_backs[_out], ^"position:z", ROW.z, 0.25)
		_out = -1


## This year's page, which nobody saw being printed.
func _add_star() -> void:
	if (book.data.pages as Array).size() > YEARS.size():
		return
	book.data = book.data.duplicate(true)
	(book.data.pages as Array).append_array(Document.find("restaurant_cellar/guide_star").pages)
	if not book.is_queued_for_deletion() and book.player == null:
		book.page = YEARS.size()
		book._draw_page()
