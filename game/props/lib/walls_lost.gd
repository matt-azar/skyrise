class_name LibWallsLost
extends Prop
## The room of lost books. Each volume tells of a real work that history lost, and
## its right page has the words that survive, if any do.
##
## Its own parts are the lamp, the table and the ceiling. The cases stand round it
## on the floor, and it fills them.

const DATA := "res://data/grand_library/walls_lost.json"
const FACE := 2.4 ## From the middle of the room to the middle of a case.
const CASES: Array[float] = [0.0, -45.0, -135.0, 135.0, 90.0] ## The turns of the cases, first to last mark.
const ROWS: Array[float] = [0.2, 0.56, 0.92, 1.28, 1.64, 2.0]
const PALE: Array[String] = ["6d6a63", "7a766c", "5f6068", "807a6c", "57585c", "8a8474", "646c70"]
const PLACES: Array[Vector2i] = [Vector2i(0, 3), Vector2i(1, 4), Vector2i(1, 2), Vector2i(2, 3), Vector2i(0, 4), Vector2i(2, 2)] ## Bay and row.

var books: Array = []

var _handles: Dictionary[String, Interactable] = {}
var _nodes: Dictionary[String, Node3D] = {}
var _reading: LibWallsReading


func _ready() -> void:
	books = Building.read_json(DATA).books
	for case_number: int in CASES.size():
		var angle := deg_to_rad(CASES[case_number])
		var frame := pivot(Vector3(-sin(angle) * FACE, 0, -cos(angle) * FACE))
		frame.rotation.y = angle
		var mine: Array = []
		for i: int in books.size():
			if i % CASES.size() == case_number:
				mine.append(books[i])
		_stock(frame, case_number, mine)


func _stock(frame: Node3D, number: int, mine: Array) -> void:
	var kept: Dictionary = {}
	for i: int in mine.size():
		kept[PLACES[i]] = mine[i]
	var rows: Array = []
	for bay: int in 3:
		var from := -0.91 + bay * 0.62
		for row: int in ROWS.size():
			var place := Vector2i(bay, row)
			if not kept.has(place):
				# Half of them are only shapes in the dust by now.
				rows.append([ROWS[row], from, from + 0.58 * (1.0 if (bay * 7 + row * 5 + number) % 3 else 0.45), 0.075, 0.27, 0.14])
				continue
			var book: Dictionary = kept[place]
			var x := from + 0.29
			rows.append([ROWS[row], from, x - 0.05, 0.07, 0.24, 0.14])
			rows.append([ROWS[row], x + 0.05, from + 0.58, 0.07, 0.24, 0.14])
			var about := {"title": book.title, "mark": "LOST", "cloth": book.cloth, "size": [0.14, 0.26, 0.046]}
			var node := LibWallsKit.stand(frame, about, Vector3(x, ROWS[row], 0.085))
			var hold := handle("Take down %s" % book.title, Vector3(0.09, 0.26, 0.09), Vector3(0, 0.13, 0), func(player: Player) -> void: read(player, book), node)
			_handles[String(book.id)] = hold
			_nodes[String(book.id)] = node
	LibWallsKit.fill(frame, rows, 40 + number, PALE)


func handle_of(id: String) -> Interactable:
	return _handles.get(id)


func reading() -> LibWallsReading:
	return _reading if is_instance_valid(_reading) else null


func read(player: Player, book: Dictionary) -> void:
	if player.station != null or book.is_empty():
		return
	var id := String(book.id)
	var node: Node3D = _nodes.get(id)
	if node != null:
		node.hide()
		sound("moby_library_shelve", to_local(node.global_position), -9.0)
	_reading = LibWallsReading.new()
	add_child(_reading)
	_reading.hint = "[Esc]  Put it back"
	_reading.finished.connect(func() -> void:
		if is_instance_valid(node):
			node.show())
	_reading.hold(player, left_of(book), right_of(book), String(book.cloth))
	_reading.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"interact") and is_instance_valid(_reading):
			_reading.leave())
	fact("lib_walls_lost:" + id)


static func left_of(book: Dictionary) -> Array:
	var page: Array = [{"gap": 6}, {"text": String(book.title).to_upper(), "font": "serif_bold", "size": 36, "center": true, "color": "2a2622"}]
	page.append({"text": book.author, "font": "serif_italic", "size": 27, "center": true})
	page.append_array([{"gap": 4}, {"line": "8a7a5c"}, {"gap": 2}, {"text": book.story, "size": 29, "spacing": 3}, {"gap": 2}])
	page.append({"text": book.lives, "font": "serif_italic", "size": 27, "color": "5a2a1f", "spacing": 2})
	return page


static func right_of(book: Dictionary) -> Array:
	var page: Array = [{"gap": int(book.get("down", 150))}]
	for line: String in book.text:
		page.append({"text": line, "font": "serif", "size": 32, "center": true, "color": "2a2622", "spacing": 6})
	if not String(book.get("from", "")).is_empty():
		page.append_array([{"gap": 26}, {"text": book.from, "font": "serif_italic", "size": 24, "center": true, "color": "6d675c"}])
	return page
