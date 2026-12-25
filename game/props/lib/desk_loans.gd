class_name LibDeskLoans
## The library's loans, in Lanthorn.memory.borrowed: {book id: {"due": "DEC 25 2026"}}.
##
## A book on loan may leave the floor in the player's hand, where it can be dropped, or
## be gone after a reload. LibDeskCart finds such books: any on loan of which there is no
## copy anywhere turns up on the return cart.

const MONTHS: Array[String] = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
const OVERDUE := &"lanthorn_book" ## The id of the thing that has been out since 1931.
## March 4, 1931 to March 4, 2026, at two cents a day.
const FINE_DAYS := 34699
const FINE := "$693.98"


static func all(from: Node) -> Dictionary:
	var library := Lanthorn.of(from)
	return library.memory.get_or_add("borrowed", {}) if library != null else {}


static func has(from: Node, id: String) -> bool:
	return all(from).has(id)


static func lend(from: Node, id: String) -> void:
	var library := Lanthorn.of(from)
	if library == null:
		return
	all(from)[id] = {"due": due()}
	library.tell(&"borrowed", {"id": id})
	refresh(from)


## Ends a loan. True if there was one. The book itself is the caller's to put away.
static func end(from: Node, id: String) -> bool:
	var library := Lanthorn.of(from)
	if library == null:
		return false
	var was := all(from).erase(id)
	if was:
		Lanthorn.stamp(from, "borrowed")
		library.tell(&"returned", {"id": id})
	refresh(from)
	return was


## The copy that is off its shelf, wherever it is, or null.
static func copy_of(from: Node, id: String) -> LibVolume:
	for node: Node in from.get_tree().get_nodes_in_group(LibVolume.GROUP):
		var volume := node as LibVolume
		if volume.book_id == id and not volume.is_queued_for_deletion():
			return volume
	return null


## Takes a book from wherever it is, the player's hands and the floor included, and puts it
## back on its shelf.
static func recall(from: Node, id: String) -> void:
	var volume := copy_of(from, id)
	if volume != null:
		var player := from.get_tree().get_first_node_in_group(&"player") as Player
		if player != null and Hands.of(player).item == volume:
			Hands.of(player).discard()
		else:
			var lying := volume.get_parent()
			(lying if lying is RigidBody3D else volume as Node).queue_free()
	all(from).erase(id)
	refresh(from)


static func refresh(from: Node) -> void:
	var tree := from.get_tree()
	(func() -> void: tree.call_group(&"lib_cases", &"refresh")).call_deferred()


## Tomorrow. It always is.
static func due() -> String:
	return words_of(int(Time.get_unix_time_from_system()) + Time.get_time_zone_from_system().bias * 60 + 86400)


static func words_of(unix: int) -> String:
	var date := Time.get_date_dict_from_unix_time(unix)
	return "%s %d %d" % [MONTHS[int(date.month) - 1], date.day, date.year]
