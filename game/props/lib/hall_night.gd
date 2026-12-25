class_name LibHallNight
extends Prop
## The place of the night reader, seat 29. The book lying open there is always the last
## one the player read, some pages further on. Nothing changes while it is watched.

const DEFAULTS: Array[String] = ["time_machine", "turn_of_the_screw", "jane_eyre"] ## Before anything was read.
const AHEAD := 9 ## Pages further on.
const AWAY := 4.0

var book := ""
var place: Dictionary = {}
## What the player had read when it was laid open here.
var behind: Dictionary = {}

var _open: LibOpenBook


func _ready() -> void:
	remember()
	_open = LibOpenBook.new()
	_open.page = 0.15
	add_child(_open)
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(_look_round)
	add_child(timer)
	FloorManager.when_complete(_lay_out)


func _lay_out() -> void:
	if is_inside_tree() and book.is_empty():
		_turn_to(wanted())


## {"id", "place"} of the last thing the player read, or a first book for the night.
func wanted() -> Dictionary:
	var library := Lanthorn.of(self)
	var last: Dictionary = library.memory.get("last_read", {}) if library != null else {}
	var id := String(last.get("id", ""))
	if not id.is_empty() and not LibBooks.entry(id, self).is_empty():
		return {"id": id, "place": last.get("place", {})}
	for first: String in DEFAULTS:
		if LibBooks.all().has(first):
			return {"id": first, "place": {}}
	return {"id": "", "place": {}}


## As the player left it, but some pages further on.
func _further(id: String, from: Dictionary) -> Dictionary:
	return LibPages.new(id, int(from.get("size", 1)), self).further(from, AHEAD if not from.is_empty() else AHEAD * 3)


func _look_round() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var away := player.global_position.distance_to(global_position)
	if away > 30.0:
		return
	if away < AWAY or player.seat != null:
		return
	var library := Lanthorn.of(self)
	if library == null or library.is_any_watched([global_position + Vector3(0, 0.1, 0), global_position + Vector3(0, 0.1, 0.5), global_position + Vector3(-0.4, 0.4, 0)] as Array[Vector3]):
		return
	var now := wanted()
	if now.id != String(behind.get("id", "")) or now.place != behind.get("place", {}):
		_turn_to(now)


func _turn_to(now: Dictionary) -> void:
	behind = now.duplicate(true)
	book = now.id
	place = _further(book, now.place) if not book.is_empty() else {}
	_open.show_book(book, place)


func capture() -> Variant:
	return behind


## The book in `behind` may be gone, or be older than what was read since.
func restore(state: Variant) -> void:
	var kept := state as Dictionary
	if not LibBooks.entry(String(kept.get("id", "")), self).is_empty():
		_turn_to({"id": String(kept.id), "place": kept.get("place", {})})
