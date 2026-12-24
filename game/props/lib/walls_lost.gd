class_name LibWallsLost
extends Prop
## The room of lost books. Each volume is a real work that history lost. Opened,
## it is blank but for what survives, which comes up in ink as one looks.
##
## Its own parts are the lamp, the table and the ceiling. The cases stand round it
## on the floor, and it fills them.

const DATA := "res://data/grand_library/walls_lost.json"
const READ := "walls_lost_read"
const FACE := 2.4 ## From the middle of the room to the middle of a case.
const CASES: Array[float] = [0.0, -45.0, -135.0, 135.0, 90.0] ## The turns of the cases, first to last mark.
const ROWS: Array[float] = [0.2, 0.56, 0.92, 1.28, 1.64, 2.0]
const PALE: Array[String] = ["6d6a63", "7a766c", "5f6068", "807a6c", "57585c", "8a8474", "646c70"]
const PLACES: Array[Vector2i] = [Vector2i(0, 3), Vector2i(1, 4), Vector2i(1, 2), Vector2i(2, 3), Vector2i(0, 4), Vector2i(2, 2)] ## Bay and row.

var books: Array = []

var _handles: Dictionary[String, Interactable] = {}
var _nodes: Dictionary[String, Node3D] = {}
var _own: Interactable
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
	_own = handle("Take down the last book", Vector3(0.16, 0.05, 0.22), Vector3(-0.17, 0.75, -0.12), func(player: Player) -> void: read(player, _their_book()))
	var node := pivot(Vector3(-0.17, 0.712, -0.12))
	node.rotation.y = 0.35
	node.name = "Own"
	LibWallsKit.when_restored(self, _show_own)
	var library := Lanthorn.of(self)
	if library != null:
		library.changed.connect(_show_own)
	_show_own()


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
	var read_before: Array = LibWallsKit.memory(self).get_or_add(READ, [])
	if id not in read_before and id != "own":
		read_before.append(id)
		if read_before.size() == books.size():
			_reading.finished.connect(func() -> void: Captions.say(self, "That is all of them. So far.", 3.0))
	fact("lib_walls_lost:" + id)


static func left_of(book: Dictionary) -> Array:
	var page: Array = [{"gap": 6}, {"text": String(book.title).to_upper(), "font": "serif_bold", "size": 34, "center": true, "color": "2a2622"}]
	page.append({"text": book.author, "font": "serif_italic", "size": 25, "center": true})
	page.append_array([{"gap": 4}, {"line": "8a7a5c"}, {"gap": 2}, {"text": book.story, "size": 23, "spacing": 3}, {"gap": 2}])
	page.append({"text": book.lives, "font": "serif_italic", "size": 22, "color": "5a2a1f", "spacing": 2})
	return page


static func right_of(book: Dictionary) -> Array:
	var page: Array = [{"gap": int(book.get("down", 150))}]
	for line: String in book.ink:
		page.append({"text": line, "font": "serif", "size": 28, "center": true, "ink": true, "color": "1f2a4a", "spacing": 6})
	if not String(book.get("from", "")).is_empty():
		page.append_array([{"gap": 26}, {"text": book.from, "font": "hand", "size": 25, "center": true, "ink": true, "color": "6d675c"}])
	return page


## The player's own, once they have been given a ticket. It is the last on the table.
func _their_book() -> Dictionary:
	var player_name := reader_name(LibWallsKit.memory(self))
	if player_name.is_empty():
		return {}
	return {"id": "own", "title": player_name, "author": "in one volume, unabridged", "cloth": "#22355c", "story": "Shelved here by mistake, or early. The catalog lists no author, no date and no number of pages.", "lives": "What survives: so far, all of it.",
		"ink": ["Still being written.", "Please do not wait for the ending."], "from": "Not lost. Only misfiled. - Mr. Pym", "down": 210}


## Looks in the ticket, however the desk keeps it.
static func reader_name(memory: Dictionary) -> String:
	for key: String in ["reader_name", "reader", "name", "ticket", "desk_ticket", "desk_name"]:
		var found: Variant = memory.get(key)
		if found is String and not (found as String).is_empty():
			return found
		if found is Dictionary and not String((found as Dictionary).get("name", "")).is_empty():
			return String((found as Dictionary).name)
	return ""


func _show_own() -> void:
	var node := get_node(^"Own") as Node3D
	var book := _their_book()
	node.visible = not book.is_empty()
	_own.enabled = node.visible
	_own.collision_layer = Interactable.LAYER if node.visible else 0
	if node.visible and node.get_child_count() == 0:
		_own.prompt = "Open " + String(book.title)
		node.add_child(LibVolume.build({"title": book.title, "mark": "", "cloth": book.cloth, "size": [0.14, 0.21, 0.03]}))
		Blocks.light_from_probes(node)
