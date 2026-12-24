class_name LibWallsNotYet
extends Prop
## The shelf behind the shelf: books that are not lost yet, because nobody has
## written them.

const BOOKS := "res://data/grand_library/walls_lost.json"

var _reading: LibWallsReading


func _ready() -> void:
	var list: Array = Building.read_json(BOOKS).not_yet
	for i: int in list.size():
		var book: Dictionary = list[i]
		var x := -1.25 + i * 0.5
		var card := words("Reserved", 0.026, Vector3(x, 1.105, 0.1045), Color("26304a"), "hand")
		card.visibility_range_end = 5.0
		if String(book.get("title", "")).is_empty():
			continue
		var node := LibWallsKit.stand(self, {"title": book.title, "mark": "", "cloth": book.cloth, "size": [0.13, 0.23, 0.03]}, Vector3(x, 1.15, 0.085))
		handle("Take down %s" % book.title, Vector3(0.12, 0.26, 0.12), Vector3(0, 0.12, 0), func(player: Player) -> void: _read(player, book, node), node)


func reading() -> LibWallsReading:
	return _reading if is_instance_valid(_reading) else null


func _read(player: Player, book: Dictionary, node: Node3D) -> void:
	if player.station != null:
		return
	node.hide()
	_reading = LibWallsReading.new()
	add_child(_reading)
	_reading.hint = "[Esc]  Put it back"
	_reading.finished.connect(func() -> void:
		if is_instance_valid(node):
			node.show())
	_reading.hold(player, LibWallsLost.left_of(book), LibWallsLost.right_of(book), String(book.cloth))
	_reading.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"interact") and is_instance_valid(_reading):
			_reading.leave())
