class_name LabFilesFile
extends Document
## A log of what has been used on this floor: the date, the time, the place and the item.
## `LabFilesDesk` notes each use, and the entries are kept in the lab's memory.

const KEPT := 72
const ROWS := 18 ## On one page
const KEY := "files_log"
const PLACES: Dictionary[String, String] = {
	"office": "Front office", "airlock": "Airlock", "west_passage": "Passage", "east_passage": "Passage", "hangar": "Hangar", "physics": "Physics", "centrifuge": "Centrifuge", "test_cell": "Test cell",
	"signals": "Signals", "crates": "Crates", "briefing": "Briefing", "observation": "Observation", "interview": "Interview", "colonel": "Office 5", "canteen": "Canteen", "life": "Life sciences", "specimens": "Specimens",
}

static var _rooms: Array = []


func _ready() -> void:
	super()
	FloorManager.when_complete(write) # What was saved is back by then.


func use(by: Player) -> void:
	page = 0
	write()
	super(by)


## Types the pages again, up to this moment.
func write() -> void:
	data = data.duplicate(true)
	data["pages"] = pages(SecretLab.of(self))
	_draw_page()


## Adds one line. `at` is where the player was, and `key` is what Facts calls the item.
static func note(lab: SecretLab, at: Vector3, key: String, is_paper := false) -> void:
	var log_: Array = lab.memory.get_or_add(KEY, [])
	var now := Time.get_datetime_dict_from_system()
	log_.append(["%s %d" % [["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"][int(now.month) - 1], now.day], "%02d:%02d" % [now.hour, now.minute], place_of(at), "Paper" if is_paper else name_of(key)])
	while log_.size() > KEPT:
		log_.pop_front()


static func pages(lab: SecretLab) -> Array:
	var log_: Array = lab.memory.get(KEY, []) if lab != null else []
	var made: Array = []
	for first: int in range(0, maxi(log_.size(), 1), ROWS):
		var rows: Array = [["DATE", "TIME", "PLACE", "ITEM"]]
		rows.append_array(log_.slice(first, first + ROWS))
		made.append([{"small": "WEIGHTS AND MEASURES, ANNEX"}, {"title": "ITEMS USED"}, {"line": true}, {"columns": rows, "points": 22}])
	return made


## The room of this floor that a point is in.
static func place_of(at: Vector3) -> String:
	if _rooms.is_empty():
		_rooms = Building.read_json("res://data/floors/secret_lab.json").get("rooms", [])
	for room: Dictionary in _rooms:
		var rect: Array = room.rect
		if at.x >= float(rect[0]) and at.z >= float(rect[1]) and at.x < float(rect[2]) and at.z < float(rect[3]):
			return PLACES.get(String(room.id), "Annex")
	return "Elevator"


## "51/Generated/Props/FilesProjector/Station" is a projector, and "ate:lab_peppermint" is a peppermint.
static func name_of(key: String) -> String:
	var what := key.get_slice(":", 1) if ":" in key else key
	if "/Props/" in what:
		what = what.get_slice("/Props/", 1).get_slice("/", 0)
	var words := Array(what.get_file().to_snake_case().split("_", false))
	if words.size() > 1 and ("/" in key or words[0] == "lab"): # The first word is the area's
		words.pop_front()
	var said := " ".join(PackedStringArray(words)).capitalize().to_lower()
	return said.left(1).to_upper() + said.substr(1, 15)
