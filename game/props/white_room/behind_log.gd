class_name WhiteRoomLog
extends Document
## The makers' log of their guest, on a clipboard. The last pages are about
## whoever is reading it: the log watches what the player does in the suite and
## writes it down, once for each thing, with the time.

const KEPT := "makers_log" # In WhiteRoom.memory.
const LOOK_SECONDS := 0.4
const STILL_SECONDS := 14.0
const LINES_PER_PAGE := 4
const MOST := 40
const MIRROR := Rect2(15.0, 6.2, 2.2, 3.6)

## What can be seen from here, and how it is understood.
const SEEN: Dictionary[String, String] = {
	"entered": "The door opened and there was one. We made the room for one. We are so pleased.",
	"returned": "It has come in again. It looked to see if everything was where it left it. It was. We are careful.",
	"left": "It has gone out by the door. We are leaving everything as it was.",
	"lay": "It has folded itself in the middle and then undone the fold. Now it is as long as the bed. We measured well.",
	"slept": "It shut its eyes and trusted us with the room.",
	"sat": "It has folded itself in the middle and stayed so. The chair is holding.",
	"still": "It stood in one place for a long while. We did not move either, to be polite.",
	"ran": "It crossed the floor much faster than the floor requires.",
	"crouched": "It has made itself short. We looked to see what it was looking for.",
	"mirror": "It came up to the glass and looked straight at us. We held our breath. It was looking at itself.",
	"slab": "It put its hand on the black one. We have never dared.",
	"reached": "It reached out from the bed. Then we had to begin again.",
	"washed": "It has been in the water room. It came out the same, but wet. It seems to be satisfied.",
	"ate": "It put some of the food inside itself. We will make more. We will make a great deal more.",
	"dressed": "It has changed its outside. Underneath it is still the same one.",
	"broke": "One thing is now several things. It looked around to see if anyone saw. We did not see.",
	"music": "Music was sent in to nobody. We thought it was very well received.",
	"rang": "The supper bell was rung, and it did not come. It was in here, ringing the bell.",
}
const CARRIED := "It has picked up %s and is showing it the room."
const READING := "It is in here with us. It has taken the clipboard from its hook. It is reading to see what it did."

## News from the rest of the floor, by a word in its name.
const NEWS: Dictionary[String, String] = {
	"wash": "washed", "bath": "washed", "shower": "washed", "soap": "washed", "ate": "ate", "eat": "ate", "meal_bell": "rang", "food": "ate",
	"drank": "ate", "drink": "ate", "robe": "dressed", "dress": "dressed", "clothes": "dressed", "wore": "dressed", "broke": "broke",
	"makers_music": "music", "sat": "sat", "slept": "slept",
}

var _room: WhiteRoom
var _next := 0.0
var _still := 0.0
var _was_at := Vector3.ZERO
var _was_in := ""


func _ready() -> void:
	super()
	data = data.duplicate(true)
	prompt = "Read the log"
	_room = WhiteRoom.of(self)
	if _room == null:
		return
	_room.news.connect(_on_news)
	Facts.event.connect(_on_event)


func use(by: Player) -> void:
	refresh()
	super(by)


## Everything written about the player, oldest first: {"id", "at", "text"}.
func written() -> Array:
	return _room.memory.get(KEPT, []) if _room != null else []


## Writes something down, unless it already happened since the room was new.
func note(id: String, text := "") -> void:
	if _room == null or not _room.is_restored:
		return
	var log_now: Array = written()
	for line: Dictionary in log_now:
		if line.id == id and int(line.get("life", 0)) == _room.lives:
			return
	log_now.append({"id": id, "at": WhiteRoomKit.hour(), "life": _room.lives, "text": text if not text.is_empty() else SEEN[id]})
	if log_now.size() > MOST:
		log_now = log_now.slice(-MOST)
	_room.memory[KEPT] = log_now


## Puts what was written after the printed pages.
func refresh() -> void:
	var pages := (Document.find(text).pages as Array).duplicate(true)
	var lines := written()
	var blocks: Array = []
	for i: int in lines.size():
		if blocks.size() >= LINES_PER_PAGE * 2:
			pages.append(blocks)
			blocks = []
		blocks.append({"small": lines[i].at})
		blocks.append({"hand": lines[i].text, "points": 44})
	if blocks.size() >= LINES_PER_PAGE * 2:
		pages.append(blocks)
		blocks = []
	blocks.append({"small": WhiteRoomKit.hour() + ", now"})
	blocks.append({"hand": READING, "points": 44})
	pages.append(blocks)
	data.pages = pages
	page = mini(page, pages.size() - 1)
	_draw_page()


func _on_news(what: StringName, _about: Dictionary) -> void:
	for word: String in NEWS:
		if String(what) == word or String(what).contains(word) and word.length() > 3:
			if NEWS[word] != "music" or _about.get("on", false):
				note(NEWS[word])
			return


func _on_event(_what: StringName, about: Dictionary) -> void:
	var subject := String(about.get("subject", ""))
	if subject == "white_room_slab":
		note("slab")
	elif subject == "white_room_reached":
		note("reached")
	elif subject.ends_with("Props/Bed/Station"):
		note("lay")


func _process(delta: float) -> void:
	if _room == null:
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = LOOK_SECONDS
	var watched := get_tree().get_first_node_in_group(&"player") as Player
	if watched == null:
		return
	var place := _room.player_place()
	var at := (_room.get_parent() as Node3D).to_local(watched.global_position)
	if place == "suite":
		_watch(watched, at)
	elif _was_in == "suite" and place in ["passage", "wardrobe"] and not written().is_empty():
		note("left")
	_was_in = place
	_was_at = at


func _watch(watched: Player, at: Vector3) -> void:
	if _was_in != "suite":
		note("returned" if written().any(func(line: Dictionary) -> bool: return line.id == "left") else "entered")
	if watched.seat != null:
		note("sat")
	var moved := at.distance_to(_was_at)
	_still = _still + LOOK_SECONDS if moved < 0.02 and watched.seat == null and watched.station == null else 0.0
	if _still > STILL_SECONDS:
		note("still")
	if moved > Player.WALK_SPEED * LOOK_SECONDS * 1.5 and moved < 4.0:
		note("ran")
	if watched._crouch > 0.8:
		note("crouched")
	var way := -watched.camera.global_basis.z
	if MIRROR.has_point(Vector2(at.x, at.z)) and way.x > 0.8:
		note("mirror")
	var held := Hands.carried(self)
	if held != null and not held.title.is_empty():
		note("carried:" + String(held.id), CARRIED % WhiteRoomKit.one(held.title))
