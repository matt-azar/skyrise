class_name LibHallNight
extends Prop
## The place of the night reader, seat 29. The book lying open there is always the last
## one the player read, some pages further on. Nothing changes while it is watched.

const SEAT := "HallChair29"
## Beside it and across from it.
const NEAR_SEATS: Array[String] = ["HallChair30", "HallChair25", "HallChair26"]
const DEFAULTS: Array[String] = ["time_machine", "turn_of_the_screw", "jane_eyre"] ## Before anything was read.
const AHEAD := 9 ## Pages further on.
const STAY := 6.0 ## Seconds.
const AWAY := 4.0
## The notes on the slip. The book and the place in it choose one.
const NOTES: Array[String] = ["Slower here.", "He should have\nstayed home.", "Read this part\naloud. Quietly.", "I had forgotten\nthe weather in it.", "She knows.\nShe has known since\npage 9.",
	"Not the ending\nI remember.", "Ask at the desk\nif there is more.", "You are catching up.", "Skipped nothing.", "Somebody has\npressed a leaf here.", "Twice, now.\nIt was better twice.", "Do not look ahead.\nI did."]

var book := ""
var place: Dictionary = {}
## What the player had read when it was laid open here.
var behind: Dictionary = {}

var _open: LibOpenBook
var _slip: Label3D
var _seat: Seat
var _stay := 0.0
var _said_warm := false


func _ready() -> void:
	remember()
	_open = LibOpenBook.new()
	_open.page = 0.15
	add_child(_open)
	var paper := pivot(Vector3(0.31, 0.0012, 0.05))
	paper.rotation.y = -0.2
	box(Vector3(0.11, 0.0012, 0.15), Vector3.ZERO, "#e9dfc4 r0.95", paper)
	_slip = words("", 0.0145, Vector3(0, 0.0012, 0), Color("3a3733"), "hand", paper)
	_slip.rotation.x = -PI / 2.0
	_slip.visibility_range_end = 4.0
	var pencil := box(Vector3(0.006, 0.006, 0.16), Vector3(0.41, 0.004, 0.06), "#c9a030 r0.5")
	pencil.rotation.y = 0.5
	handle("Read the slip", Vector3(0.13, 0.04, 0.17), Vector3(0.31, 0.02, 0.05), func(_player: Player) -> void: Captions.say(self, "“%s”" % _slip.text.replace("\n", " "), 3.0))
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(_look_round)
	add_child(timer)
	FloorManager.when_complete(_find_seats)


func _find_seats() -> void:
	if not is_inside_tree():
		return
	_seat = _seat_of(SEAT)
	if _seat != null:
		_seat.used.connect(_on_sat)
	if book.is_empty():
		_turn_to(wanted())


func _seat_of(chair: String) -> Seat:
	var node := get_parent().get_node_or_null(chair)
	return node.find_children("*", "Seat", true, false)[0] as Seat if node != null else null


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
	_keep_company(player)
	if away < AWAY or player.seat != null:
		return
	var library := Lanthorn.of(self)
	if library == null or library.is_any_watched([global_position + Vector3(0, 0.1, 0), global_position + Vector3(0, 0.1, 0.5), global_position + Vector3(-0.4, 0.4, 0)] as Array[Vector3]):
		return
	var now := wanted()
	if now.id != String(behind.get("id", "")) or now.place != behind.get("place", {}):
		_turn_to(now)
	var lamps := get_tree().get_first_node_in_group(LibHallLamps.GROUP) as LibHallLamps
	if lamps != null and not lamps.lit[lamps.reader]:
		lamps.set_lit(lamps.reader, true)


func _keep_company(player: Player) -> void:
	var beside := player.seat != null and NEAR_SEATS.any(func(chair: String) -> bool: return _seat_of(chair) == player.seat)
	_stay = _stay + 0.5 if beside else 0.0
	if _stay == STAY:
		sound("page", Vector3.ZERO, -16.0, 0.9)
		Lanthorn.stamp(self, "night")


func _on_sat(_player: Player) -> void:
	Captions.say(self, "The seat is warm." if not _said_warm else "Still warm.", 3.0)
	_said_warm = true


func _turn_to(now: Dictionary) -> void:
	behind = now.duplicate(true)
	book = now.id
	place = _further(book, now.place) if not book.is_empty() else {}
	_slip.text = NOTES[absi(hash(book) + hash(str(place))) % NOTES.size()]
	_open.show_book(book, place)


func capture() -> Variant:
	return behind


## The book in `behind` may be gone, or be older than what was read since.
func restore(state: Variant) -> void:
	var kept := state as Dictionary
	if not LibBooks.entry(String(kept.get("id", "")), self).is_empty():
		_turn_to({"id": String(kept.id), "place": kept.get("place", {})})
