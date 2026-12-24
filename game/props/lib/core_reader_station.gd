class_name LibReaderStation
extends ActivityStation
## Gives the open book the player's keys and mouse, and hands them back, also to a
## lectern, chair or ladder where the player was busy before.

var reader: LibReader

var _before: ActivityStation
var _stopped: Prop


func _init(new_reader: LibReader) -> void:
	super()
	reader = new_reader
	wants_mouse = true
	event_name = &"item_read"
	prompt = "Read"


func station_key() -> String:
	return "book:" + reader.book.id if reader != null else "book"


func use(by: Player) -> void:
	_before = by.station
	if _before != null: # What it belongs to must not listen to the keys that turn pages.
		var owner_of_it: Node = _before
		while owner_of_it != null and not owner_of_it is Prop:
			owner_of_it = owner_of_it.get_parent()
		if owner_of_it != null and owner_of_it.is_processing():
			_stopped = owner_of_it as Prop
			_stopped.set_process(false)
	super(by)


## Esc closes a picture first, and then the book.
func leave() -> void:
	if player == null or reader != null and reader.is_reading() and reader.step_back():
		return
	var who := player
	super()
	if is_instance_valid(_stopped):
		_stopped.set_process(true)
	_stopped = null
	if is_instance_valid(_before) and _before.is_inside_tree() and _before.player == who and who.is_inside_tree():
		who.enter_station(_before)
	_before = null


func _exit_tree() -> void:
	reader = null
	super()


func _station_input(event: InputEvent) -> void:
	if reader != null:
		reader.handle(event)
