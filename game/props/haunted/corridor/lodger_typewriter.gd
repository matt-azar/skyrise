extends HotelTypewriter
## Ivy's machine, with her last page still in it. Words left in it are answered,
## when nobody is looking.

const PAGE: Array[String] = ["Dear whoever has it next,", "", "The window sticks. Push, then ask.", "Do not mind the corridor. Do not", "count it, either. The third door", "is best on a Thursday.", "", "I have left you the good pillow", "and"]


func _ready() -> void:
	super()
	lines = PackedStringArray(PAGE)
	has_paper = true
	_change_sheet()


func _process(delta: float) -> void:
	if _station.in_use():
		return
	var house := HauntedHouse.of(self)
	if house == null or house.is_watched(to_global(STRIKE + Vector3(0, 0.08, 0))):
		_alone = minf(_alone, WAIT - 1.5)
		return
	_alone += delta
	if _alone < WAIT:
		return
	if _is_owed:
		_is_owed = false
		_owed = reply_to("\n".join(lines)) if has_words() else ""
	if _owed.is_empty():
		_slide_to(0.0, 0.3)
		set_process(false)
		return
	_alone = WAIT - (0.5 if _owed[0] == "\n" else randf_range(0.09, 0.2))
	var letter := _owed[0]
	_owed = _owed.substr(1)
	if not type(letter):
		_owed = ""


## What is typed under the player's words.
static func reply_to(text: String) -> String:
	var said := text.to_lower()
	for clue: Array in [
		["rent", "it is paid. it was always\npaid."],
		["key", "under the light."],
		["who", "only the lodger."],
		["where", "through the third door, if\nyou are quick."],
		["corridor", "forty meters. on a good day."],
		["hello", "hello. mind the third door."],
		["bag", "i am only packed. i am not\ngone."],
		["thank", "leave the window open for me."],
		["?", "ask the room. it has been\nhere longer."],
	]:
		if said.contains(clue[0]):
			return "\n\n" + String(clue[1])
	var others: Array[String] = ["that is better than how i\nhad it.", "yes. go on.", "i will finish it on thursday."]
	return "\n\n" + others[absi(hash(text)) % others.size()]
